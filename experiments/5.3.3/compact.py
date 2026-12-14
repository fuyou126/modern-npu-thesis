"""Memory-conscious adapter for one AllReduce per process. Only patch the build copy."""
from pathlib import Path
import sys

base = Path(sys.argv[1]).resolve()
if base.parent != Path("/tmp") or not base.name.startswith("ch532."):
    raise ValueError("Expected a temporary build tree")
system = base / "astra-sim-alibabacloud/astra-sim/system"


def edit(s, old, new, n=1):
    if s.count(old) != n:
        raise ValueError(f"Unexpected source version: {old}")
    return s.replace(old, new)


# Workload metadata and per-rank JSON headers are unchanged. Decode each rank
# when the stock adapter converts that rank's operations to flow models.
p = system / "MockHcclFlowModel.cc"
s = '#include <fstream>\n' + p.read_text()
s = edit(s, "const auto &operations = result.rank_operations[rank];", r"""
        auto &operations = result.rank_operations[rank];
        if (operations.size() == 1 && operations.front().operation == "Sidecar") {
            const char *ops[] = {"TxAck","RxAck","TxWithReduce","TxAsync","RxAsync",
                "RxWaitDone","TxWaitDone","TxDataSignal","RxDataSignal","MemCopy",
                "HcclReduceAsync","Post","Wait","EmptyCopy"};
            auto streamName = [](unsigned id) -> std::string {
                return id ? "subStream_" + std::to_string(id-1) : "masterStream";
            };
            std::ifstream file("rank" + std::to_string(rank) + ".ops", std::ios::binary);
            file.exceptions(std::ios::failbit | std::ios::badbit);
            uint32_t length;
            file.read(reinterpret_cast<char*>(&length), sizeof(length));
            operations.clear();
            operations.reserve(length);
            for (uint32_t i=0; i<length; ++i) {
                int32_t row[9];
                file.read(reinterpret_cast<char*>(row), sizeof(row));
                auto &o = operations.emplace_back();
                o.index=i; o.stage=row[0]; o.phase=row[1]; o.operation=ops[row[2]];
                o.src=row[3]; o.dst=row[4]; o.msg_size=row[5];
                o.stream={streamName(row[6])};
                if (row[7]>=0) o.stream_remote={streamName(row[7])};
                o.protocol = row[8] ? "HCCS" : "RoCE v2";
                // EmptyCopy in these models has zero duration.
            }
        }
""")
# One collective, one group. Do not copy a 4 kB group identifier into every
# pending network callback. The original group remains in Workload and Layer.
s = edit(s, "convertResultToFlowModelsForRank(op, result, rank, additional, layer_seq, comm_group_key)",
         'convertResultToFlowModelsForRank(op, result, rank, additional, layer_seq, "all")')
p.write_text(s)

p = system / "collective/HcclFlowScheduler.hh"
s = p.read_text()
# Intern immutable attributes within a queue. Preserve every event and its ID.
s = edit(s, "MockHccl::FlowModels _flow_models;", r"""
        struct CompactQueue {
            using F = MockHccl::SingleFlow;
            struct Row {
                int type, id, src, dst, index, stage, phase;
                uint64_t bytes;
            };
            std::deque<Row> items;
            std::vector<F> kinds;
            void push(const F &f, bool front=false) {
                int i=0;
                for (; i<(int)kinds.size(); ++i) {
                    const F &k=kinds[i];
                    if (k.flow_type==f.flow_type && k.protocol==f.protocol &&
                        k.stream==f.stream && k.stream_remote==f.stream_remote &&
                        k.during_time==f.during_time && k.count==f.count &&
                        k.data_type==f.data_type && k.assigned_stream==f.assigned_stream &&
                        k.is_multi_stream==f.is_multi_stream && k.additional==f.additional &&
                        k.layer_seq==f.layer_seq && k.comm_group_key==f.comm_group_key) break;
                }
                if (i==(int)kinds.size()) kinds.push_back(f);
                Row r{i,f.flow_id,f.src,f.dst,f.index,f.stage,f.phase,f.msg_size};
                if (front) items.push_front(r); else items.push_back(r);
            }
            F front() const {
                auto &r=items.front();
                F f=kinds[r.type];
                f.flow_id=r.id; f.src=r.src; f.dst=r.dst; f.index=r.index;
                f.stage=r.stage; f.phase=r.phase; f.msg_size=r.bytes;
                return f;
            }
            void pop() { items.pop_front(); }
            bool empty() const { return items.empty(); }
            void clear() { items.clear(); }
        };
        CompactQueue _flow_models;
""")
s = edit(s, "std::queue<MockHccl::SingleFlow> flow_queue;", "CompactQueue flow_queue;")
# Consecutive posts on the AHC helper stream can precede their paired waits.
s = edit(s, "std::map<std::string, bool> registers;", "std::map<std::string, unsigned> registers;")
p.write_text(s)

p = system / "collective/HcclFlowScheduler.cc"
s = p.read_text()
s = edit(s, "this->_flow_models[f.first] = f.second;",
         "if (!is_multi_stream_algorithm_) _flow_models.push(f.second);", 3)
s = edit(s, "assert(this->_flow_models.count(f.first) == 0);", "")
a = s.index("if (!is_p2p && current_flow_index")
b = s.index("current_flow_index++;", a)
s = s[:a] + r"""if (_flow_models.empty()) {
                if (!send_packets && !recv_packets && !send_signals && !recv_signals &&
                    !local_ops && !intra_ops) exit();
                return;
            }
            auto flow = _flow_models.front();
            _flow_models.pop();
            // Phase output is disabled. Timeline logging uses the layer clock.
            """ + s[b:]
s = edit(s, "registers[stream_name] = true;", "registers[stream_name]++;")
s = edit(s, "ctx.registers[wait_for_stream] = false;", "ctx.registers[wait_for_stream]--;")
a = s.index("std::queue<MockHccl::SingleFlow> temp_queue;")
b = s.index("if (!target_ctx.is_processing)", a)
s = s[:a] + """target_ctx.flow_queue.push(target_ctx.waiting_queue.front(), true);
                target_ctx.waiting_queue.pop();
                """ + s[b:]
p.write_text(s)
