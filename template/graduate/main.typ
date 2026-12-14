#import "/template.typ": (
  Assign, For, If, IfElseChain, Line, While, algorithm, capfig, capsubfig, captab, equation-note, graduate-thesis, zh,
)

#show: graduate-thesis.with(
  ref-par-indent: "first-line", // 参考文献段落格式："none" | "first-line" | "hanging"
  degree: "master", // "master" | "doctor"，研究生学位级别
  track: "professional", // "academic" | "professional"，培养类型
  anonymous: false, // 是否开启盲审模式
  english-writing: false, // 是否用英文写作（国际研究生论文）
  colored-cover: true, // 是否启用彩色封面
  info: (
    title: ("面向大规模昇腾集群的","集合通信算法建模仿真与优化"),
    title-en: "面向大规模昇腾集群的集合通信算法建模仿真与优化",
    student-id: "2024262970",
    class-no: "TP311.1",
    author: "张樊",
    author-en: "Zhang Fan",
    department: "计算机学院",
    major: "计算机技术",
    supervisor: ("王云岚", "副教授"),
    supervisor-en: "Yunlan Wang",
    submit-date: (2026, 12),
    // 默认为全盲审模式，如果需要指定评阅人名单，可以在 info 中添加 reviewers 字段，如下所示：
    // reviewers: (
    //   ("xxx", "教授", "西北工业大学"),
    //   ("yyy", "教授", "西北工业大学"),
    // ),
    defence-committee: (
      date: (2026, 3, 9),
      chairman: ("赵某某", "教授", "西北工业大学"),
      members: (
        ("周某某", "教授", "西北工业大学"),
        ("吴某某", "副教授", "西北工业大学"),
      ),
      secretary: ("郑某某", "讲师", "西北工业大学"),
    ),
  ),
  abstract: (
    content: [
      在大模型分布式训练中，集合通信是影响集群扩展效率的重要因素。同一集合通信算子的执行时间既受消息大小和链路带宽影响，也取决于算法如何切分数据、安排流间同步以及并行使用不同层级链路。为分析算法编排与网络传输对通信性能的共同影响，本文面向昇腾集合通信库（HCCL），设计并实现了集合通信算法性能模型与网络仿真框架，在此基础上提出并实现了适用于大规模集群分层拓扑的分层多树集合通信算法，并用建模仿真工具验证其性能。

      在算法建模方面，构建并实现了基于原子操作分解的算法性能模型：将 HCCL 中全规约（AllReduce）、全收集（AllGather）和规约散播（ReduceScatter）等算子的典型算法分解为数据传输、同步、内存拷贝和规约计算等原子操作，按参与计算卡生成操作序列，支持万卡规模算法建模。将建模生成的操作序列与 HCCL 算法分析验证工具对比，原子操作类型和执行次序与验证工具结果一致。

      在网络仿真方面，设计并实现了昇腾网络流量仿真工具，基于 SimAI 和 NS-3 适配 910B、910C 服务器互连组网拓扑。工具对节点内 HCCS 链路采用时延带宽模型，对节点间 RDMA 链路实现逐包级仿真；针对大规模集群通信中可能出现的局部拥塞和路由选路问题，实现流量控制与网络拥塞算法以保证仿真精度。实验表明，网络仿真结果与真实集群通信性能的对比误差约 7.11%。

      在集合通信算法方面，目前 AI 集群训练通常需要千卡或万卡级规模，大规模集群通信卡数增多，组网通常采用分层拓扑，不同层级的节点间链路存在带宽不均衡问题，现有算法在复杂组网拓扑下难以发挥最优性能。针对大规模集群中各服务器参与通信卡数不等、节点内外链路带宽不均衡难以充分利用的问题，提出并实现了一种面向 910 服务器非均衡分层组网拓扑的分层多树集合通信算法：根据参与卡数和互连层级组织数据分片与转发，通过多流并行调度使节点内数据聚合或分发与跨节点传输重叠，以减少链路空闲时间。基于仿真框架验证，该算法的通信性能相比 HCCL 现有分层 Ring 算法有显著提升。
										
    ],
    keywords: ("昇腾集群", "集合通信", "性能建模", "网络仿真","分层多树通信算法"),
    funding: "",
  ),
  abstract-en: (
    content: [
      In distributed training of large-scale AI models, collective communication is a critical factor affecting cluster scalability. The execution time of a collective communication operation depends not only on message size and link bandwidth but also on how the algorithm partitions data, schedules inter-stream synchronization, and concurrently utilizes communication links at different hierarchical levels. To investigate the combined effects of algorithm orchestration and network transmission on communication performance, this thesis designs and implements a collective communication algorithm performance model and a network simulation framework for the Huawei Collective Communication Library (HCCL). Based on this framework, a hierarchical pipelined collective communication algorithm suitable for hierarchical network topologies in large-scale clusters is proposed and implemented, and its performance is evaluated using the developed modeling and simulation tools.

      For algorithm modeling, a performance model based on atomic operation decomposition is developed and implemented. Typical algorithms for collective communication operations in HCCL, including AllReduce, AllGather, and ReduceScatter, are decomposed into atomic operations such as data transmission, synchronization, memory copying, and reduction computation. Operation sequences are generated for each participating accelerator, supporting algorithm modeling at the scale of tens of thousands of accelerators. By comparing the generated operation sequences with the results obtained from the HCCL algorithm analysis and verification tool, the consistency of atomic operation types and execution order is confirmed.

      For network simulation, an Ascend network traffic simulation tool is designed and implemented based on SimAI and NS-3, with support for the interconnection topologies of Ascend 910B and 910C servers. The tool employs a latency-bandwidth model for intra-node HCCS links and packet-level simulation for inter-node RDMA links. To address potential localized congestion and routing issues in large-scale cluster communication, flow control and network congestion control mechanisms are implemented to ensure simulation accuracy. Experimental results show that the deviation between the simulated communication performance and that measured on real clusters is approximately 7.11%.

      For collective communication algorithm optimization, contemporary AI training typically requires clusters comprising thousands or tens of thousands of accelerators. As the number of participating accelerators increases, hierarchical network topologies are commonly adopted, resulting in bandwidth imbalances among communication links at different hierarchical levels. Consequently, existing algorithms struggle to achieve optimal performance under complex network topologies. To address the challenges of unequal numbers of participating accelerators across servers and insufficient utilization of imbalanced intra-node and inter-node link bandwidths, this thesis proposes and implements a hierarchical pipelined collective communication algorithm for unbalanced hierarchical network topologies of Ascend 910 servers. The proposed algorithm organizes data partitioning and forwarding according to the number of participating accelerators and the interconnection hierarchy. Through parallel multi-stream scheduling, intra-node data aggregation or distribution overlaps with inter-node data transmission, thereby reducing link idle time. Evaluation using the developed simulation framework demonstrates that the proposed algorithm achieves significant communication performance improvements over the existing hierarchical Ring algorithm in HCCL.
										
    ],
    keywords: ("Ascend clusters", "collective communication", "performance modeling", "network simulation","hierarchical pipelined communication"),
    funding: "",
  ),
  // bibliography: none, // 不渲染参考文献页（正文含 @cite 时勿置 none）
  appendix: [
    附录是学位论文主体的补充，并不是必需的。

    =
    附录编号依次编为附录A、附录B。附录标题各占一行，按一级标题编排。每一个附录一般应另起一页编排，如果有多个较短的附录，也可接排。
  ],
  acknowledgement: [
    致谢是作者对该文章的形成作过贡献的组织或个人予以感谢的文字记载，语言要诚恳、恰当、简短。致谢内容可以包括但不限于：国家科学基金、资助研究工作的奖学金基金、合同单位、资助或支持的企业、组织或个人；协助完成研究工作和提供便利条件的组织或个人；在研究工作中提出建议和提供帮助的人；给予转载和引用权的资料、图片、文献、研究和调查的所有者；其他应感谢的组织和个人。
  ],
  // —— 成果页（仅研究生）：bib 模式与手动模式二选一 ——
  // bib 模式（默认）：读取 graduate/achievements.bib，按 GB/T 7714 渲染、从 [1] 连续编号；
  //   achievements-bibliography: none 可整页关闭成果页。
  // 手动模式：给 achievements 传 content 数组，每个元素是一条成果的完整著录文本；
  //   条目原样输出、自动编号 [1][2]…，适合专利、获奖、项目等不便写成 bib 条目的成果。
  //   传入后 achievements-bibliography 被忽略。
  achievements: (
  [作为主力成员参与高性能计算中心与华为合作项目“AI集群通信流量和存储IO建模仿真”的研发工作，2025.06-2026.03],
  ),
  // achievements: (
  //   [航小天, 李四. 面向学位论文的智能排版方法研究[J]. 计算机学报, 2026, 49(1): 1-12.], // 期刊论文
  //   [航小天. 一种学位论文排版辅助装置: 中国, CN202610000000.0[P]. 2026-01-01.],       // 专利
  //   [航小天. 省级科技进步奖: 一等奖. 2026.],                                        // 获奖等自由形式条目同样原样照排
  // ),
  // scan-declaration: none, // 不显示签字声明；默认 auto 显示内置 graduate/figures/硕博论文签字版声明.pdf
)

= 绪论

== 研究背景

随着大语言模型（Large Language Model，LLM）参数规模的增长，单张计算卡的存储容量和计算能力已难以满足模型训练的需求。以 DeepSeek-V4-Pro 为例，该模型的总参数量达到 1.6 万亿@deepseek2026v4，若采用 16 位浮点数表示，仅存储全部模型参数就需要约 3.2~TB 的空间，训练时还需额外存储梯度、优化器状态和中间激活值@rajbhandari2020zero。为此，大语言模型通常采用多机多卡的分布式训练方式。Narayanan 等人将数据并行、张量并行和流水线并行相结合，利用 3072 个图形处理器（Graphics Processing Unit，GPU）开展了万亿参数语言模型的训练实验@narayanan2021megatron。

在分布式训练中，集合通信是各计算卡交换模型参数、同步梯度的重要手段。例如使用数据并行(Data Parallel)时，每张卡保存一份完整的模型副本，各卡分别利用不同的训练样本计算梯度，再通过全规约（AllReduce）对梯度求和，使各模型副本依据相同的梯度更新参数@jiang2020byteps。优化后的全分片数据并行（Fully Sharded Data Parallel）中，模型参数分散存储在各个计算卡上。各卡通过全收集（AllGather）获取当前计算所需的参数，在反向传播过程中通过规约散播（ReduceScatter）完成梯度的规约与分发@zhao2023fsdp。

当模型结构和全局批次大小一定时，增加模型副本数可以减少每张卡处理的样本数，但每个副本需要同步的梯度数据量保持不变@lee2022scalability。训练框架通常在反向传播过程中分批发起梯度同步，使部分通信与后续各层的梯度计算重叠@li2020ddp。随着单卡计算时间缩短，反向计算结束时尚未完成的梯度同步可能延迟参数更新，限制集群的扩展效率。例如，Han 等人在 BERT 模型的分布式训练实验中发现，随着服务器数量的增加，网络带宽竞争加剧，集合通信耗时随之增加，计算过程难以掩盖额外的通信开销，导致模型训练的扩展效率显著下降@han2025vclos。

昇腾集群中的华为集合通信库（Huawei Collective Communication Library，HCCL）为分布式训练框架提供 AllReduce、AllGather 和 ReduceScatter 等集合通信算子，支持环形（Ring）、网状（Mesh）等多种通信算法@zhou2025ascend。然而，在一些复杂的集群拓扑下，HCCL中的现有算法无法达到最优性能，例如当各服务器参与通信的卡数不等时，HCCL 在这种拓扑下使用Ring算法，会导致机间链路成为瓶颈，无法充分利用机内高速链路的带宽，进而导致算法的整体性能下降。

在千卡或万卡级的大规模集群上测试集合通信算法的性能，需占用大量计算和网络资源。因此，需要使用高精度的网络仿真工具来验证算法在大规模集群下的通信耗时，定位性能瓶颈并优化算法@gui2025multiverse。然而，现有的大模型训练仿真工具 SimAI 基于 NCCL（NVIDIA
Collective Communications Library）的执行逻辑生成通信流@wang2025simai，无法还原 HCCL 算法中昇腾计算卡调度逻辑，因此目前仍缺乏有效的建模仿真手段来分析 HCCL 算法在大规模昇腾集群下的执行性能。

针对以上问题，为了准确地对大规模昇腾AI集群的集合通信性能仿真，本文依次对HCCL集合通信算法建模、大规模昇腾集群网络流量仿真、非均衡分层集合通信算法等内容展开研究。先设计并实现算法建模和网络仿真工具，然后利用仿真工具测试现有算法在非均衡分层拓扑下的性能瓶颈，设计并实现在非均衡拓扑下性能更优的集合通信算法。



== 国内外研究现状
=== 集合通信算法性能建模

同一集合通信算子通常有多种实现算法，不同算法的性能往往随消息大小和参与通信的进程数而变化，为了测试不同算法在不同使用场景下的性能差异，需要在真实集群上反复进行通信实验@traff2025broadcast。为了减少测试开销，研究人员可以通过建立性能模型预估不同集合通信算法的执行时间。

在消息传递接口（Message Passing Interface，MPI）上，研究人员常用时延带宽模型或其扩展模型估计集合通信算法的执行时间。例如 Wilkins 等人利用时延带宽模型，比较了 MPI 中多种全收集（AllGather）和全规约（AllReduce）算法在不同消息大小和进程数下的性能，并讨论了通信路径和网络拥塞对算法性能的影响@wilkins2023generalized。

通过修改集合通信的数据分片方式，可以影响算法整体的执行效率，例如 Träff 基于线性开销模型对流水方式的广播(Broadcast)算法进行了优化，根据消息大小和进程数选择流水广播的最优分片大小@traff2025broadcast。Nuriyev 和 Lastovetsky 根据 Open MPI 中广播算法的实现代码，建模分析了各阶段能够并行执行的非阻塞收发操作，并利用各算法的实测数据估计算法的最优参数@nuriyev2021comparison。

在对集合通信进行性能建模时，也需要考虑GPU和网卡之间的对应关系，例如 Liu 等人根据 AllGather 和 AllReduce 中各分片的接收和转发次序确定消息间的依赖关系，并在 LogGP 模型中考虑单卡的并发收发能力和多卡共享网卡时的带宽竞争@liu2025parameterized。同时，通信库使用的传输协议也会影响同一算法的执行时间，Hu 等人对 NCCL 的研究表明，低时延（Low Latency，LL）协议则将每 4 字节数据与 4 字节的有效性标志一同发送，可以通过增加传输量为代价来降低小消息的同步开销@hu2025nccl。

为了还原集合通信库中不同算法的分片的传输过程，通常可以将一次集合通信算法的执行过程拆分成多个点对点通信操作。Wang 等人使用 SimCCL 拦截 NCCL 的集合通信调用，在不传输实际数据的情况下获取每次点对点通信的收发双方、数据量和传输路径@wang2025simai。Shen 等人在 ATLAHS 中根据各 GPU 的执行轨迹确定流内操作的先后顺序，再结合 NCCL 选用的通信算法、通道数和传输协议，将集合通信算子分解为具有依赖关系的发送、接收和计算任务@shen2025atlahs。

针对昇腾集群，Zhou 等人在性能分析系统中分别分析了 AllReduce 的数据传输开销和同步等待开销。以传输结束后的同步为例，先完成传输的计算卡需要等待最慢的计算卡，然后通过二者传输耗时之差估计前者的等待时间@zhou2025ascend。这种方法实现了对昇腾集群上点对点通信操作的性能分析，但是不同的算法所依赖的点对点通信操作不同，为了分析整个集合通信过程性能开销，需要对HCCL集合通信算法开展性能建模的研究。


=== 大规模AI集群网络性能仿真



=== 面向分层拓扑的集合通信算法优化

== 研究内容

== 论文结构

= 集合通信与昇腾集群网络技术基础
#import "figures/chapter2.typ": fabric-comparison, pipeline-schedule

本文主要研究大规模昇腾AI集群网络场景下的集合通信算法仿真和优化技术，因此本章首先介绍分布式训练中的集合通信背景知识和昇腾集群服务器互连结构，随后对昇腾集群上的集合通信算法相关原理进行了阐述。

== AI集群中的集合通信

=== 分布式训练方式与通信域划分
#import "figures/chapter2.typ": training-parallelism

在大规模AI集群分布式训练中，数据和模型通常分布在不同的计算卡上，各计算卡完成本地梯度计算得到的结果只是全局梯度的一部分。为了让每个计算卡都得到完整的全局梯度，通常需要使用一系列集合通信原语来让各个计算卡互相通信，例如全规约（AllReduce）集合通信原语规定了各卡最终应该拿到所有卡共同规约后的数据，各个数据块在哪里完成规约、经哪些链路传递，以及何时读写相应的存储区域都由具体的集合通信算法决定。@ch2-parallelism 以两张计算卡为例，对比了三种并行方式下的分工与通信。

#capfig(
  training-parallelism,
  caption: [两卡训练中三种并行方式的任务划分与通信],
  label: <ch2-parallelism>,
)

数据并行（Data Parallelism，DP）在多张计算卡上分别保存相同的模型副本，并将训练数据划分到各计算卡上独立完成前向计算和反向传播。由于各计算卡使用的训练样本不同，反向传播得到的梯度也存在差异。为保证模型参数更新的一致性，各计算卡通常通过全规约（AllReduce）算子对本地梯度进行求和与同步，使每张计算卡获得相同的全局梯度，并据此完成参数更新。因此，梯度同步是数据并行中集合通信的主要应用场景。

张量并行（Tensor Parallelism，TP）通过将模型层内部的权重矩阵和计算任务划分到多张计算卡上，降低单卡的计算量与存储需求。由于各计算卡仅完成部分张量运算，需要通过集合通信对局部计算结果进行规约或拼接。以矩阵乘法 $Y = X W$ 为例，沿内积维度将 $X$ 按列分块、$W$ 按行分块，第 $i$ 张计算卡完成局部矩阵乘法 $X_i W_i$，随后通过全规约算子得到完整的计算结果 $Y = sum_i X_i W_i$。根据张量划分方式及后续算子对输入数据的需求，张量并行还需要使用全收集（AllGather）和规约散播（ReduceScatter）算子完成张量的重组与分发。

流水线并行（Pipeline Parallelism，PP）沿模型的网络深度将不同层划分到多个计算阶段，相邻阶段主要通过点对点通信传递前向传播的激活值和反向传播的梯度。在大规模分布式训练中，通常将上述三种并行方式组合使用，形成混合并行训练模式。不同并行方式对应的通信任务在参与卡数、通信数据量、通信频率及同步依赖关系等方面存在显著差异。随着集群规模的扩大，集合通信所涉及的计算卡数量和跨节点数据传输量不断增加，其通信性能逐渐成为影响分布式训练效率与集群可扩展性的关键因素。

昇腾集群使用的华为集合通信库（Huawei Collective Communication Library，HCCL）通过通信域管理集合通信成员的相关资源。每个成员在域内有唯一的编号，称为 Rank。本文采用一张计算卡对应一个通信Rank的抽象，以 $p$ 表示当前通信域的成员数，域内编号从 $0$ 到 $p-1$。在混合并行场景中，同一张卡可以加入多个通信域，在各域内的编号也可以不同，通过这种划分方式可以确定参与集合通信的Rank成员全局编号。

=== 全规约、规约散播与全收集的通信语义
#import "figures/chapter2.typ": collective-example

以下用四张卡说明三种原语的输入与输出。图中深色方格标出原向量的第 3 个元素及其规约结果，箭头表示数据的逻辑流向。

*全规约（AllReduce）* 将各卡输入向量中相同位置的元素进行规约，所有卡均获得完整的规约结果。设通信域内有 $p$ 个 Rank，Rank $i$ 的输入向量 $x_i$ 包含 $n$ 个元素，每个元素占 $b$ 字节，单卡输入数据量为 $M = n b$ 字节。采用求和规约时，各卡的输出向量 $y_i$ 满足

$ y_i[k] = y[k] = sum_(r=0)^(p-1) x_r[k], quad 0 <= i < p, quad 0 <= k < n. $ <ch2-sum>

如@ch2-slices 所示，第 3 列求和得到 $3 + 7 + 11 + 15 = 36$。逐列求和后，每张卡均得到向量 $(28, 32, 36, 40)$，输出数据量仍为 $M$ 字节。

#capfig(
  collective-example("AllReduce"),
  caption: [四卡AllReduce中各 Rank 的输入与完整求和结果],
  label: <ch2-slices>,
)

*规约散播（ReduceScatter）* 对相同位置的元素执行规约，每张卡仅保留分配给自己的结果分片。设 $n$ 能被 $p$ 整除，将各输入向量按相同边界划分为 $p$ 个等长的连续分片，记 Rank $i$ 的第 $j$ 号分片为 $x_(i,j)$。Rank $j$ 的输出为 $y^((j)) = sum_(i=0)^(p-1) x_(i,j)$，数据量为 $M/p$ 字节。

如@ch2-reduce-scatter 所示，每个Rank只输出一个规约后的分片，Rank 0 至 Rank 3 分别得到 28、32、36 和 40。第 3 列的求和仍包含四张卡的贡献，但只有 Rank 2 保留结果 36。

#capfig(
  collective-example("ReduceScatter"),
  caption: [四卡ReduceScatter中求和结果的分片归属],
  label: <ch2-reduce-scatter>,
)

*全收集（AllGather）* 将各卡提供的分片按域内 Rank 编号递增的顺序拼接，使每张卡获得相同的完整向量。设各卡的输入均为 $M/p$ 字节，则每张卡的输出为 $M$ 字节。拼接时，Rank $j$ 提供的分片在输出向量中的起始字节偏移为 $j M/p$，与该分片到达接收端的先后次序无关。

如@ch2-all-gather 所示，Rank 2 提供的 36 被写入所有输出向量的第 3 个位置。最终所有卡的第3个数据分片的位置都为36，这一过程只复制和拼接数据，不执行规约操作。

#capfig(
  collective-example("AllGather"),
  caption: [四卡AllGather中各 Rank 的分片拼接顺序与输出],
  label: <ch2-all-gather>,
)

集合通信中的单卡输入与输出规模并不能直接反映链路上的通信量。以@ch2-reduce-scatter 中的 Rank 2 为例，虽然其输出只有一个元素，但计算 36 仍需要其他三张卡的贡献。这些数值可以分别传给 Rank 2，也可以在转发途中先合并为部分和。因此，估计通信量还需要确定具体算法中的收发对象、传输轮次和每轮的分片大小。

== 昇腾集群的互连架构

集合通信算法给出的收发关系描述了数据的逻辑流向，两个 Rank 之间实际经过数据链路取决于网络互联拓扑，本节主要讨论昇腾910服务器网络互联拓扑。

=== 910B 服务器内全互连与跨服务器通信

910B服务器采用机内8卡全互联的组网结构，服务器内的神经网络处理器（Neural Processing Unit，NPU）通过高速互连链路 HCCS 两两相连。一台服务器有 8个NPU，每个NPU和其他NPU之间都有一条双向链路，链路个数共计28条。全互连结构使得一张卡可以同时向多个对端收发不同数据。

远程直接内存访问（Remote Direct Memory Access，RDMA）允许通信设备直接访问已授权的远端内存区域。910B 服务器模型采用 RoCE（RDMA over Converged Ethernet）在以太网上实现跨服务器的 RDMA 传输。在叶脊网络（Spine-Leaf）中，同一叶交换机下的两台服务器可经该交换机转发数据。若两台服务器接入不同的叶交换机，数据还需经过脊交换机转发。多个独立的数据流可能选中同一上行端口，产生局部拥塞的情况。

设一台Leaf交换机连接服务器的下行端口总带宽为 $B_"down"$，连接Spine交换机的上行端口总带宽为 $B_"up"$，两者均按单方向统计，带宽收敛比定义为 $rho = B_"down" / B_"up"$。当 $rho > 1$ 且下行端口同时上行发送的数据时，会导致上行端口无法同时承载全部流量。

=== 910C 超节点互连与跨超节点通信

在采用超节点的组网方式下，高速互连的覆盖范围可以扩展到多台服务器。以 910C 服务器超节点为例，同一超节点内的NPU可以通过 HCCS 通信，节点内与节点之间分别采用不同层级的 HCCS 互连，跨超节点则使用 RoCE 互连。

如@ch2-fabric 所示，每台服务器都配置 8 张 NPU 卡。910C 服务器内的 8 张卡接入一级交换机 HCCS Switch（L1），同一超节点内各服务器的一级交换机通过二级交换机 HCCS Switch（L2）互连，不同超节点内的NPU需要使用RoCE链路通信。

#capfig(
  fabric-comparison,
  caption: [910B 与 910C 服务器组网拓扑],
  label: <ch2-fabric>,
)

以@ch2-fabric 中的 0 号卡为例，向同机的 2 号卡发送数据时，910B 通过 HCCS 直连链路传输，910C 则通过本机的 L1 交换机转发。向服务器 B 的 8 号卡发送数据时，910B 需要使用 RoCE，而 910C 的两台服务器同属超节点 1，数据依次经过服务器 A 的 L1、超节点 1 的 L2 和服务器 B 的 L1 交换机。若 910C 的 0 号卡向超节点 2 的 16 号卡发送数据，则需使用 RoCE 链路。

== 昇腾集合通信算法与执行机制

HCCL可以在不同拓扑层级选用不同算法。数据块跨机发送必须先等待机内数据就绪，机内分发又依赖跨机规约结果，数据块的发送时机取决于流的调度和数据快在缓冲区内的位置。

=== 主从流、缓冲区与同步机制
#import "figures/chapter2.typ": buffer-layout, stream-tasks, transport-example

HCCL 通过HCCS链路或RDMA链路在不同 Rank 的缓冲区之间交换数据，通过流和同步信号控制数据搬运与规约操作的执行顺序。

*（1）缓冲区（Buffer）*

HCCL 集合通信算子使用的缓冲区按用途可分为以下四类。

输入缓冲区（Input~Buffer）存放当前 Rank 参与集合通信的原始数据，输出缓冲区（Output~Buffer）存放当前 Rank 的计算或通信结果，两者的地址在HCCL调用时通过集合通信接口传入。

通信缓冲区（CCL~Buffer）是一组地址固定、可由对端 Rank 通过通信链路访问的存储区域。HCCL 在通信域初始化时为各 Rank 分配 CCL\_In 和 CCL\_Out 两块通信缓冲区，同一通信域内的不同算子可以复用这两块缓冲区。

临时缓冲区（Scratch~Buffer）用于存放算法执行过程中产生的中间数据。临时缓冲区可用于暂存算法产生的中间数据，临时缓冲区的申请大小需要在通信算法初始化时显式指定。

@ch2-memory 给出了将 Rank 0 的输入数据传至 Rank 1 输出缓冲区的过程。Rank 0 首先将数据从 Input~Buffer 拷贝至本卡的 CCL~Buffer，再经通信链路将数据传至 Rank 1 的 CCL~Buffer。Rank 1 收到数据后，将其拷贝至本卡的 Output~Buffer。

#capfig(
  buffer-layout,
  caption: [Rank 间各缓冲区的逻辑关系与数据搬运路径],
  label: <ch2-memory>,
)

*（2）同步通知（Notify）*

Notify 是 NPU 上用于任务同步的硬件资源，既用于同一 Rank 内主流与从流之间的同步，也用于不同 Rank 之间的数据收发同步。Notify 相关操作可以分为 Post 和 Wait 两种。

Post 将对应的 Notify 寄存器置为 1，若寄存器的值已为 1，则不执行任何操作。Wait 在寄存器的值为 0 时阻塞当前流。当该值变为 1 时，Wait 将其复位为 0，然后推进当前流继续执行后续任务。通过合理分配同步通知可以控制各个流上的操作执行顺序。

*（3）主流与从流（Stream）*

流是 NPU 上承载任务序列的硬件资源，可执行直接数据拷贝、同步和规约等任务。调用集合通信接口时传入的流称为主流（Master~Stream），HCCL 为并行执行通信任务而额外申请的流称为从流（Slave~Stream）。同一条流上的任务按下发顺序执行，不同流上没有依赖关系的任务可以并发执行。

@ch2-streams 给出一条主流和一条从流通过两组 Post 和 Wait 任务实现同步的过程。主流使用 Notify~1 执行 Post 后，从流的 Wait 解除阻塞状态。此后，主流上的 Task A 和 Task B 可与从流上的 Task X 和 Task Y 并行执行，各流内的任务按顺序执行。

#capfig(
  stream-tasks,
  caption: [主流与从流之间的任务执行顺序及同步],
  label: <ch2-streams>,
)

从流完成 Task Y 后使用 Notify~2 执行 Post，主流完成 Task B 后使用 Notify~2 执行 Wait。若主流先到达 Wait 处，则需阻塞直到从流发出同步通知。若从流先发出同步通知，则主流到达 Wait 处时不需要阻塞，可直接将 Notify~2 复位然后继续推进。

*（4）传输链路（Transport）*

两个 Rank 之间传输数据前需要建立通信链路。HCCL 中的 SDMA 协议对应 HCCS 链路，RDMA 协议对应 RoCE 链路。不同链路独立申请 Notify 资源，链路的每一端有 Ack 、 DataSignal 、DataAck 等 Notify ，每个Notify对应一个硬件寄存器。

跨 Rank 同步时，一端通过 Post 将对端的 Notify 置为 1，对端在本地执行相应的 Wait。以 Rank 0 通过 SDMA 读取 Rank 1 的数据为例，双方分别使用 Rank 0 的 Ack 和 Rank 1 的 DataSignal 完成两次同步，执行流程如@ch2-link-sync 所示。

#capfig(
  transport-example("SDMA"),
  caption: [Rank 0 通过 SDMA 读取 Rank 1 数据的同步过程],
  label: <ch2-link-sync>,
)

Rank 1 在源数据就绪后执行 TxAck。Rank 0 的 Rx~Ack 通过后，执行 Read 读取对端数据。读取结束后，Rank 0 执行 TxDataSignal，通知 Rank 1 读取已完成。Rank 1 的 RxDataSignal 通过后，即可继续使用本次传输的缓冲区。

如@ch2-rdma-sync 所示，Rank 0 通过 RDMA 向 Rank 1 写入数据时，Rank 1 先执行 TxAck，表明目标缓冲区已就绪。Rank 0 的 RxAck 通过后，依次执行 Write 和 TxDataSignal。由于 RDMA 写操作异步执行，此时数据可能仍在传输途中。

#capfig(
  transport-example("RDMA"),
  caption: [Rank 0 通过 RDMA 向 Rank 1 写入数据的同步过程],
  label: <ch2-rdma-sync>,
)

Rank 1 的 RxDataSignal 通过时，数据已写入目标缓冲区。随后，Rank 1 执行 TxDataAck，将 Rank 0 的 DataAck 置为 1。Rank 0 的 RxDataAck 通过后，才能确认对端已完成接收。

为避免同一链路上相邻两次传输相互干扰，上述两种流程均使用 Ack 同步开始。SDMA 读操作使用 DataSignal 同步，RDMA 写操作使用 DataAck 同步。

=== Mesh、Ring、RHD 和 Pipeline 的执行流程
#import "figures/chapter2.typ": mesh-direct, mesh-streams, ring-gather, ring-direct, rhd-gather

AllGather 算子在不同拓扑下可以采用不同的通信算法。设通信域内有 $p$ 个 Rank，Rank $i$ 的输入数据块为 $D_i$。各 Rank 的输出缓冲区均划分为 $p$ 个等长区域，按编号 $0$ 至 $p-1$ 依次存放 $D_0$ 至 $D_(p-1)$。以下以 AllGather 为例，结合各 Rank 的缓冲区状态和主从流调度关系，说明四种常见的HCCL算法实现AllGather算子。

*（1）Mesh 算法*

Mesh 算法主要用于机内 Rank 之间的全互连拓扑。每个 Rank 使用一条主流和 $p-1$ 条从流。主流负责本地数据拷贝，每条从流负责读取一个对端的数据。以 Rank 0 为例，主从流的执行流程如@ch2-mesh-direct 所示。图中的 Post(3) 和 Wait(3) 分别表示主流依次向三条从流发送通知和等待三条从流返回通知。

#capfig(
  mesh-direct,
  caption: [四卡 AllGather 中 Rank 0 的 Mesh 算法执行流程],
  label: <ch2-mesh-direct>,
)

第一阶段，各 Rank 的主流执行 MemCopy，将本地输入数据从 Input~Buffer 拷贝至 CCL\_Out，随后执行 Post 通知各条从流。从流的 Wait 执行后，与对应的 Rank 执行 TxAck 和 RxAck，确认双方的数据均已就绪，再执行 Post 通知主流。主流收到所有从流的通知后，完成第一阶段的同步。

第二阶段，主流再次执行 Post，通知各从流开始读取数据，同时将本地 CCL\_Out 中的 $D_0$ 拷贝至 Output~Buffer 的第一个位置。从流 1、2 和 3 分别通过 HCCS 链路读取对端 CCL\_Out 中的 $D_1$、$D_2$ 和 $D_3$，直接写入本卡输出缓冲区的对应位置。各从流完成 DataSignal 同步后向主流执行 Post。主流的三次 Wait 均执行完成后，Rank 0 的输出缓冲区中已有全部数据。

*（2）Ring 算法*

Ring 算法将通信域内的 Rank 按顺序连接成环。每个 Rank 从左侧相邻的 Rank 接收数据，向右侧相邻的 Rank 发送数据。取四卡逻辑环 $0 arrow.r 1 arrow.r 2 arrow.r 3 arrow.r 0$，则 Rank 0 的左侧为 Rank 3，右侧为 Rank 1。每一轮执行过程中 CCL\_Out 中的数据分布如@ch2-ring-gather 所示。

#capfig(
  ring-gather,
  caption: [四卡 Ring AllGather 的数据传输方向与各轮缓冲区状态],
  label: <ch2-ring-gather>,
)

初始时，各 Rank 仅在 CCL\_Out 的对应位置存放本地数据块。每轮通信开始时，Rank 0 执行 TxAck，通知 Rank 3 本端已准备好接收数据，并通过 RxAck 等待 Rank 1 的通知。随后，Rank 0 执行 TxAsync 向 Rank 1 发送数据块，执行 RxAsync 从 Rank 3 接收数据块。若还有下一轮通信，则在本轮收发完成后，将刚收到的数据块作为下一轮的发送数据。

第一轮，Rank 0 发送 $D_0$，接收 $D_3$。第二轮，Rank 0 将 $D_3$ 转发给 Rank 1，接收 Rank 3 在上一轮得到的 $D_2$。第三轮，Rank 0 转发 $D_2$，接收 $D_1$。 Rank 0 将接收到的三个数据块按源 Rank 编号写入指定位置，最终得到全量数据。对于 $p$ 个 Rank，Ring 算法经 $p-1$ 轮收发即可获得其余全部数据块。

*（3）RHD 算法*

递归折半与倍增（Recursive Halving-Doubling，RHD）算法在执行时每一轮通信量一次翻倍或减半，每一轮的通信对端也随通信步长改变。若通信域内有 $2^k$ 个 Rank，第一轮由相邻 Rank 两两交换数据，第二轮与相邻的步长为2的左右两个对端交换数据。以 AllGather 为例，每轮结束后各 Rank 持有的数据块数量翻倍，经过 $k$ 轮即可完成AllGather，ReduceScatter的传输路径则相反。

当 $p$ 不是 2 的整数次幂时，需先将参与递归交换的 Rank 数调整为 $q = 2^floor(log_2 p)$。令 $r = p-q$，将前 $2r$ 个 Rank 划入第一组（Part 1），其余 Rank 划入第二组（Part 2）。以 $p=5$ 为例，$q=4$，$r=1$，Rank 0 和 1 属于Part 1，Rank 2、3 和 4 属于Part 2。算法分为合并、组内交换和回传三个阶段，如@ch2-rhd-gather 所示。

#capfig(
  rhd-gather,
  caption: [五卡 AllGather RHD 的执行过程],
  label: <ch2-rhd-gather>,
)

第一阶段，第一组中的奇数号 Rank 将本地数据块发送给相邻的偶数号 Rank。Rank 1 将 $D_1$ 发送给 Rank 0 后等待回传，Rank 0 保存 $D_0$ 和 $D_1$。第二组中的三个 Rank 保留各自的输入。此时参与后续通信的 Rank 依次为 0、2、3 和 4，将其在通信子组内重新编号为 0、1、2 和 3。

第二阶段，各 Rank 根据子组内编号确定通信对端。在第 $i$ 轮交换中，子组编号为 $j$ 的 Rank 与编号为 $j ⊕ 2^(i-1)$ 的 Rank 交换已有数据块，其中 $i$ 从 1 开始，$⊕$ 表示按位异或。通信双方先进行 Ack 同步，再执行 TxAsync 和 RxAsync，收发完成后进入下一轮。

第二阶段的第一轮交换中，Rank 0 与 Rank 2 交换数据，双方均获得 $D_0$、$D_1$ 和 $D_2$。Rank 3 与 Rank 4 交换数据，双方均获得 $D_3$ 和 $D_4$。第二轮交换中，Rank 0 与 Rank 3、Rank 2 与 Rank 4 分别交换这两组数据，四个 Rank 均获得全部五个数据块。由于 Rank 0 在合并阶段多接收了一个数据块，第二轮中 Rank 0 向 Rank 3 发送三个块，只需接收两个块。

第三阶段，Rank 0 将完整结果回传至 Rank 1。至此，五个 Rank 均按原通信域的编号顺序保存 $D_0$ 至 $D_4$。当 $p$ 为 2 的整数次幂时，$r=0$，无需执行合并和回传。

*（4）Pipeline 算法*

在多机多卡场景下,由于机内和机间带宽不均衡,要完成集合通信通常需要逐层完成,例如AllGather需要先在机内分别执行一次AllGather,然后在机间再执行一次AllGather。在 910B 多机多卡下,也可以使用 Pipeline 算法在机内和机间同时执行集合通信,先在不同服务器的同号卡之间执行 Ring，再在每台服务器内部执行 Mesh。Pipeline 算法将机内分发安排到机间 Ring 的各轮传输过程中，使当前数据块的机内分发与机间转发可以同时进行。

以三台服务器、每台两张参与卡为例，服务器 A、B 和 C 上的 Rank 分别为 0 和 1、2 和 3、4 和 5。各服务器上机内编号相同的卡组成 $0 arrow.r 2 arrow.r 4 arrow.r 0$ 和 $1 arrow.r 3 arrow.r 5 arrow.r 1$ 两个环。@ch2-pipeline 左侧以 Rank 5 的输入块 $D_5$ 为例，给出了每轮的机间转发与机内分发过程，右侧给出了 Rank 0 在各轮结束时的输出缓冲区内容。

#capfig(
  pipeline-schedule,
  caption: [三机六卡 Pipeline AllGather 中 $D_5$ 的传输路径及 Rank 0 的接收过程],
  label: <ch2-pipeline>,
)

第一轮，各 Rank 向环上的下一张卡发送本地数据块，同时在本机内交换各自的输入。Rank 5 将 $D_5$ 发往服务器 A 的 Rank 1 和本机的 Rank 4。与此同时，Rank 0 从 Rank 4 收到 $D_4$，从本机的 Rank 1 收到 $D_1$。

第二轮，各 Rank 转发上一轮从其他服务器收到的数据块。Rank 1 收到 $D_5$ 后，沿环将其发送给服务器 B 的 Rank 3，同时通过机内链路将其发送给 Rank 0。此轮 Rank 0 还从 Rank 4 收到 $D_2$。

机间 Ring 结束后，各 Rank 还需在机内分发最后一轮接收的数据块。Rank 3 将 $D_5$ 发送给 Rank 2，Rank 1 将 $D_3$ 发送给 Rank 0。此时 Rank 0 的输出缓冲区中按顺序存放了 $D_0$ 至 $D_5$。其他 Rank 完成最后一次机内交换后，也得到了完整的AllGather结果。

上述同号卡配对方式要求两台服务器上的卡数能够一一对应。若服务器A和服务器B上的卡个数不相同，会导致服务器卡数少的服务器无法参与全部 Ring ,最终遗失部分数据,最终算法无法正确执行。

== 通信性能分析与网络仿真方法

从算法流程可以确定每一轮发送的数据量及其通信关系，要通过这些信息得到算法的完成时间，还需计算每次传输、规约和同步的耗时。当链路负载较稳定时，可以通过带宽和时延建立近似模型表示传输开销。当多条通信流占用同一端口时，会产生局部网络拥塞，需要进一步分析网络状态的变化。

=== 时延带宽模型与通信开销估计

时延带宽模型将一次点对点传输的耗时分为固定时延和随消息大小增长的传输时间。设 $m$ 为本次传输的有效字节数，$alpha$ 为启动与传输路径引入的固定时延，$B$ 为该链路的有效带宽，$beta = 1/B$ 为传输一个字节所需的时间，则

$ T_"tx"(m) = alpha + m beta = alpha + m/B. $ <ch2-tx>

当 $m$ 远小于 $alpha B$ 时，减少一次通信启动通常比少传输一部分数据更有效。随着消息增大，传输速率对耗时的影响随之增大。为比较算法本身的开销，假设各 Rank 同时开始，使用参数相同且无竞争的全双工链路，每轮可同时发送和接收等量数据，规约与传输串行执行，暂不计额外的拷贝和同步指令开销。记 $K$ 为通信轮数，$V$ 为单个 Rank 的累计发送字节数，$U$ 为其参与本地规约的字节数。在各轮负载对称时，全规约的估计耗时为

$ T_"AR" = K alpha + V beta + U gamma. $ <ch2-ar>

对等长分片的 Ring 算法，ReduceScatter和AllGather各需 $p-1$ 轮，每轮发送 $M/p$ 字节。对 $p = 2^k$ 的 RHD 算法，折半阶段每轮发送量依次为 $M/2, M/4, dots, M/p$，累加得到 $(p-1) M/p$，倍增阶段以相反顺序发送等量数据。取 $p = 8$，可得到@ch2-cost 所列的通信量和轮数。

#captab(
  caption: [八卡全规约中 Ring 与 RHD 的单卡理论开销],
  label: <ch2-cost>,
  columns: (12%, 29%, 29%, 8%, 11%, 11%),
)[
  | 算法 | ReduceScatter各轮发送量 | AllGather各轮发送量 | $K$ | $V$ | $U$ |
  | --- | --- | --- | --- | --- | --- |
  | Ring | 每轮 $M/8$，共 7 轮 | 每轮 $M/8$，共 7 轮 | 14 | $frac(7 M, 4)$ | $frac(7 M, 8)$ |
  | RHD | $M/2, M/4, M/8$ | $M/8, M/4, M/2$ | 6 | $frac(7 M, 4)$ | $frac(7 M, 8)$ |
]

将@ch2-cost 的结果代入@eqt:ch2-ar，Ring 比 RHD 多出的时间为 $8 alpha$，差值与 $M$ 无关。这里的 $V$ 只统计发送方向，接收数据量与之相同。实际执行时，RHD 每轮改变通信伙伴，较大的分片可能集中经过同一组上行链路，Ring 的固定邻接关系则使路径负载与环内邻接关系密切相关。判断哪一种算法性能更优，需要考虑不同的使用场景。

流在执行过程中可能会受到阻塞影响，因此执行时间可能会受限于其他正在执行的流。设某条流在 $t_w$ 时刻执行 Wait，相应通知在 $t_s$ 时刻到达，忽略指令自身的执行开销，则由依赖引起的等待时间为

$ T_"wait" = max(0, t_s - t_w). $ <ch2-wait>

例如，机内规约在时刻 5 完成，跨机接收在时刻 7 完成，下一操作依赖两者的结果，则其最早开始时刻为 7。若机内规约延长 1 个时间单位，等待时间相应缩短，下一操作的开始时刻不变。若跨机接收延长 1 个时间单位，下一操作就会推迟到时刻 8。

=== SimAI 与 NS-3 的仿真原理
#import "figures/chapter2.typ": simulation-flow

在分布式训练中，各 Rank 上梯度计算的完成时刻决定了相应数据何时可以发送，数据在网络中的传输时间又会影响后续计算的开始时刻。NS-3 以数据包为单位，模拟数据在网络节点之间的传输过程。SimAI 从训练任务出发，模拟一次迭代中计算与通信的执行过程。将两者结合，可以分析一条链路上的流量变化如何影响训练迭代时间。

*（1）NS-3 离散事件网络仿真*

NS-3 是面向网络协议与网络系统研究的开源离散事件仿真器。在 Riley 和 Henderson 介绍的 NS-3 体系结构中，离散事件仿真内核负责推进仿真时间，各网络模型负责描述设备与协议的行为。节点（Node）承载应用程序和协议栈，网络设备（NetDevice）负责数据包的发送与接收，信道（Channel）连接网络设备并描述信号的传播过程。通过配置节点之间的连接关系、设备发送速率和信道传播时延，可以构建具有不同拓扑和链路特性的网络。

NS-3 将数据包到达、端口发送完成和定时器到期等引起系统状态变化的操作表示为事件。每个事件包含预定执行时刻、事件处理函数及其参数。默认顺序仿真器从事件队列中取出时间戳最小的事件，将仿真时钟推进到该时刻，再调用相应的处理函数。时间戳相同的事件按调度先后执行。处理函数可以改变端口或队列的状态，也可以安排新的事件。函数在主机上的运行时间不计入仿真时间，模型中具有持续时间的过程通过不同事件之间的时间间隔表示。

以 NS-3 的点对点链路模型为例，设两个数据包先后到达同一发送端口，端口初始空闲，采用先进先出队列。第一个包在 $t_0$ 时刻开始发送，包长为 $L$ 比特，端口速率为 $C$ 比特每秒，信道传播时延为 $d$。仿真器在 $t_0 + L/C$ 时刻处理发送完成事件，在 $t_0 + L/C + d$ 时刻处理对端接收事件。若第二个包在 $t_1$ 时刻到达，且 $t_0 < t_1 < t_0 + L/C$，则它需在发送队列中等待 $t_0 + L/C - t_1$。第一个包发送完毕后，端口即可发送第二个包，此时第一个包仍在信道中传播。

*（2）SimAI 分布式训练仿真*

Rashidi 等提出的 ASTRA-sim 将训练工作负载、集合通信算法与硬件互连分层建模，用于研究并行策略与硬件配置对分布式训练性能的影响。对于相同的模型和并行规模，发起通信的时机和集合通信库选择的算法都会改变网络中的流量分布。为表示这些差异，Wang 等提出了面向大语言模型训练的仿真工具 SimAI，在生成工作负载和分解集合通信时分别引入训练框架与通信库的执行逻辑。SimAI 中的系统仿真组件在 ASTRA-sim 的基础上扩展而来。

SimAI 的工作负载生成器根据模型结构、批次大小和并行策略等配置，在单台主机上运行 Megatron、DeepSpeed 等训练框架中组织计算与通信任务的代码，跳过实际的跨卡数据传输。生成的工作负载记录各计算模块、集合通信算子及其依赖关系。例如，反向传播中某一组参数的梯度计算完成后，若后续计算不依赖该组梯度的规约结果，则梯度同步与后续计算可以重叠。执行引擎依据这些依赖关系调度任务，前序任务完成时，检查哪些后续任务已具备执行条件。

计算仿真器根据目标设备和计算配置查询预先测得的计算模块耗时。需要更细粒度的估计时，可将模块分解为计算内核，分别估计其执行时间。通信仿真器则基于 NVIDIA 集合通信库（NCCL）中与拓扑搜索、通信通道建立和算法选择有关的逻辑，截取底层收发操作，生成包含源 Rank、目的 Rank 和传输字节数等信息的点对点通信流。

SimAI 提供不同粒度的通信性能估计方法。分析模式利用总线带宽估计集合通信耗时，适合快速比较多组训练配置。若要分析多条通信流对交换机端口的竞争，可采用细粒度仿真模式，将点对点通信流交由基于 NS-3 扩展的网络后端处理。SimAI 与 NS-3 在这一模式下的分工如@ch2-events 所示。

#capfig(
  simulation-flow,
  caption: [SimAI 训练任务调度与 NS-3 网络仿真过程],
  label: <ch2-events>,
)



== 本章小结
本章介绍了分布式训练中的集合通信需求，说明了通信域的划分方式与常用集合通信算子的基本语义。结合昇腾 910B 和 910C 集群的互连架构，阐述了网络拓扑对数据传输路径的影响，并梳理了 HCCL 典型集合通信算法的执行流程和同步机制。最后还概述了基于时延带宽模型的通信开销估计方法与基于离散事件的网络仿真方法，为后续的集合通信性能建模、网络流量仿真和算法优化奠定了基础。

= HCCL 集合通信算法建模技术研究

分布式训练工作负载通常以集合通信算子为单位描述通信需求，而网络仿真需要确定每次传输的收发双方、数据量和发起时刻。因此本章研究基于原子操作分解的 HCCL 集合通信算法建模方法，以 Ring 和 RHD AllReduce 算法为例，阐述如何生成逐卡操作序列，并结合原子操作开销、流间同步和跨卡收发依赖估计算子耗时。

== 建模目标与总体方法

在@ch2-mesh-direct 和@ch2-ring-gather 所示的四卡 AllGather 中，设每卡输入 1024 字节，无论采用 Mesh 算法 还是 Ring 算法，Rank~0 均需接收 3072 字节的有效数据。以其中的数据块 $D_2$ 为例，采用 Mesh 算法时，Rank~0 可通过一条从流直接读取 Rank~2 的 $D_2$，同时通过另外两条从流读取 $D_1$ 和 $D_3$。采用 Ring 时，Rank~3 先在第一轮接收 $D_2$，再在第二轮将其转发给 Rank~0。仅根据数据量估计耗时，无法反映两种算法在传输路径和数据就绪时间上的差异。

本文的HCCL 集合通信算法建模是分析一次集合通信算法执行过程，还原各 Rank 上的操作顺序及其同步依赖，进而估计算子耗时。依据所选算法的分片与调度规则，将各卡的执行过程分解为数据传输、内存拷贝、规约计算和同步等原子操作。对一组操作序列，可以假设在没有链路竞争和网络拥塞的情况下，通过分析各类原子操作的开销估计各流的完成时间。

=== 算子输入、通信域与算法选择规则
#import "figures/chapter3.typ": allgather-selection

建模依赖算子调用中的基本通信参数，例如算子类型、通信域、数据类型和元素个数等。对于 Broadcast 等算子，还需要指定根 Rank。设通信域包含 $p$ 个 Rank，每个元素占 $b$ 字节。将通信元素个数统一记为 $c$，三种常用算子的单卡输入、输出数据量如@ch3-count 所示。

#captab(
  caption: [集合通信算子的计数参数与单卡数据量],
  label: <ch3-count>,
  columns: (19%, 19%, 28%, 17%, 17%),
)[
  | 算子 | 计数参数 | $c$ 的含义 | 输入量/B | 输出量/B |
  | --- | --- | --- | --- | --- |
  | AllReduce | count | 每卡参与规约的元素数 | $c b$ | $c b$ |
  | ReduceScatter | recvCount | 通信后每卡持有的元素数 | $p c b$ | $c b$ |
  | AllGather | sendCount | 每卡初始持有的元素数 | $c b$ | $p c b$ |
]

在上述四卡 AllGather 中，若每卡输入 1024 个 INT8 元素，则 $c=1024$，$b=1$，完整向量的大小为 $M=p c b=4096$ 字节。Rank $i$ 提供的数据块 $D_i$ 在输出缓冲区中的起始偏移为 $i c b$ 字节。数据块的存放位置由域内编号决定，传输所用的链路取决于通信双方在整个集群组网拓扑中的连接关系。

令序列 $G=(g_0,g_1,dots,g_(p-1))$ 表示通信域，其中 $g_i$ 为域内 Rank $i$ 对应的全局卡号。根据 $g_i$ 和集群拓扑，可确定该卡所属的服务器及超节点。以@ch2-fabric 中的 910B 集群为例，当 $G$ 由 $(0,1,2,3)$ 变为 $(0,1,8,9)$ 时，$g_2$ 由 2 变为 8。此时 $D_2$ 的起始偏移仍为 2048 字节，但 Rank~2 向 Rank~0 直接发送 $D_2$ 所用的链路已由机内 HCCS 变为跨机 RoCE。

本文参考 HCCL 中各算子的实现，按算子类型分别设计了算法选择规则。@ch3-allgather-selection 以 AllGather 为例，给出了显式指定和自动选择算法的流程。为比较不同算法的执行过程，可保持算子参数和通信域不变，显式指定待建模的算法。若参与卡数和互连拓扑满足该算法的要求，组件按指定算法生成逐卡操作序列，否则终止本次建模。

未指定算法时，组件根据通信域和集群拓扑判断通信域是否跨机。单机通信时，组件依据机内拓扑和参与卡数选择 Mesh、Double Ring 等算法。在 910B 集群中，若通信域跨越多台服务器，组件优先检查 Pipeline 的适用条件。若不满足 Pipeline 条件，则根据参与卡数、互连拓扑和消息大小，在 RHD、Ring 和非均衡层次环（Nonuniform Hierarchical Ring，NHR）等算法中选择。

参与卡数会影响 RHD 的通信轮数。当 $p$ 为 2 的整数次幂时，RHD 只需 $log_2 p$ 轮交换即可完成AllGather，无需执行额外的的合并和回传。在环形拓扑上传输大消息时，优先使用 Ring算法，确保网络流量均衡。

#capfig(
  allgather-selection,
  caption: [ AllGather 算法的选择流程],
  label: <ch3-allgather-selection>,
)

=== 逐卡原子操作序列生成
#import "figures/chapter3.typ": mesh-dependencies

选定算法后，建模组件依据算法的分片与调度规则，为每个 Rank 生成一条原子操作序列，并以 JSON 格式输出。每个 Rank 对应一个数组，数组中的记录按操作的执行顺序排列。每条记录包含 13 个字段，其含义如@ch3-operation-fields 所示。

#captab(
  caption: [逐卡原子操作序列中的字段及含义],
  label: <ch3-operation-fields>,
  columns: (23%, 19%, 58%),
  align: (col, row) => if col == 2 and row > 1 { left } else { center },
  cell-inset: (x: 0.5em, y: 0.45em),
)[
  | 字段名 | 数据类型 | 含义 |
  | --- | --- | --- |
  | index | 整数 | 当前原子操作的序号，从 0 开始 |
  | stage | 整数 | 操作所属的算法阶段编号 |
  | phase | 整数 | 操作所属的通信轮次编号 |
  | stream | 字符串数组 | 执行该操作的本地流列表 |
  | stream\_remote | 字符串数组 | 当前操作的远端流列表 |
  | operation | 字符串 | 原子操作类型，如 MemCopy、Post 和 Wait |
  | src | 整数 | 当前原子操作的源 Rank 编号 |
  | dst | 整数 | 当前原子操作的目的 Rank 编号 |
  | msg\_size | 整数 | 该操作的通信量字节数 |
  | start\_time | 浮点数 | 操作的开始时刻（μs） |
  | end\_time | 浮点数 | 操作的结束时刻（μs） |
  | during\_time | 浮点数 | 操作的持续时间（μs） |
  | alg\_bw | 浮点数 | 该操作的所用的链路带宽 |
  | protocol | 字符串 | 通信协议标识，如 HCCS, RoCE v2 |
]

同一 Rank 上的多条流可以并发执行。根据 stream 字段将操作分配给相应的流，各流按 index 递增的顺序执行本流的操作。机内流间同步时，stream\_remote 在 Post 操作中列出接收通知的流，在 Wait 操作中列出发出通知的流。机间跨卡同步时，src 和 dst 分别给出发送和接收信号的 Rank 编号。

以单机四卡 Mesh AllGather 为例，每卡输入 1024 个 INT8 元素。@ch3-mesh-trace 列出了 Rank~0 读取对端数据前的部分操作记录。 将 masterStream 记为M，将 subStream\_0、subStream\_1 和 subStream\_2 分别记为 $S_0$、$S_1$ 和 $S_2$，以“—”表示空列表。数据量以字节为单位，起止时刻以微秒为单位，保留三位小数。

#captab(
  caption: [四卡 Mesh AllGather 中 Rank 0 的操作序列],
  label: <ch3-mesh-trace>,
  columns: (7%, 7%, 12%, 17%, 12%, 5%, 5%, 12%, 12%, 11%),
  cell-inset: (x: 0.2em, y: 0.45em),
)[
  | index | stage | stream | stream\_remote | operation | src | dst | msg\_size | start\_time | end\_time |
  | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
  | 0 | 0 | M | — | MemCopy | 0 | 0 | 1024 | 0.000 | 0.034 |
  | 1 | 0 | M | $S_0$,$S_1$,$S_2$ | Post | 0 | 0 | 4 | 0.034 | 10.034 |
  | 2 | 0 | $S_0$,$S_1$,$S_2$ | M | Wait | 0 | 0 | 4 | 0.000 | 10.034 |
  | 3 | 1 | $S_0$ | — | TxAck | 0 | 3 | 4 | 10.034 | 20.034 |
  | 4 | 1 | $S_0$ | — | RxAck | 3 | 0 | 4 | 20.034 | 30.034 |
  | 5 | 1 | $S_1$ | — | TxAck | 0 | 2 | 4 | 10.034 | 20.034 |
  | 6 | 1 | $S_1$ | — | RxAck | 2 | 0 | 4 | 20.034 | 30.034 |
  | 7 | 1 | $S_2$ | — | TxAck | 0 | 1 | 4 | 10.034 | 20.034 |
  | 8 | 1 | $S_2$ | — | RxAck | 1 | 0 | 4 | 20.034 | 30.034 |
  | 9 | 1 | $S_0$,$S_1$,$S_2$ | M | Post | 0 | 0 | 4 | 30.034 | 40.034 |
  | 10 | 1 | M | $S_0$,$S_1$,$S_2$ | Wait | 0 | 0 | 4 | 10.034 | 40.034 |
  | 12 | 1 | $S_0$,$S_1$,$S_2$ | M | Wait | 0 | 0 | 4 | 40.034 | 50.034 |
  | 13 | 1 | M | $S_0$,$S_1$,$S_2$ | Post | 0 | 0 | 4 | 40.034 | 50.034 |
]

在Stage 0，主流将本卡的 1024 字节数据 $D_0$ 拷贝至 CCL\_Out，随后执行 Post 通知三条从流。index 2 的 Wait 对应三条从流各自的等待操作。三条从流于 10.034~μs 同时收到通知，随即并行执行阶段 1 中序号为 3、5 和 7 的 TxAck。

以从流 $S_1$ 为例，按@ch3-mesh-trace 中的 stream 字段筛选出该流的记录。按序号排列后，该流依次执行 Wait（2）、TxAck（5）、RxAck（6）、Post（9）和 Wait（12），括号内为 index 号。在 HCCL 通信库中，同步信号数据包在链路上占4字节，因此算法建模时也将同步信号的 msg\_size 均记为 4，表示数据量为 4 字节。

@ch3-mesh-dependencies 中的箭头表示操作完成的先后约束。三条从流分别与对端完成同步后，各自执行 Post（序号 9）。主流收齐三条通知后，才能结束 Wait（序号 10）并再次通知各从流，待所有从流完成同步后才能开始搬运后续数据。

#capfig(
  mesh-dependencies,
  caption: [四卡 Mesh AllGather 中 Rank 0 读取对端数据前的同步],
  label: <ch3-mesh-dependencies>,
)

== 原子操作抽象与开销建模

本文将执行流上的一次发送、接收、拷贝、规约或同步称为原子操作。一次跨卡传输可以在两张卡上各产生一条记录，一条 Wait 记录也可对应多条从流发出的通知。建模时需要结合实际通信执行情况，为通信两端的Rank生成对应的原子操作，并记录通信量、通信链路等信息。

=== 点对点数据传输与收发配对
#import "figures/chapter3.typ": broadcast-pair

本文按功能将原子操作分为数据传输、内存拷贝、规约计算和同步四类。前三类操作直接处理分片，耗时与分片长度有关。同步操作的耗时取决于信号传递时间和各流到达同步点的时刻。

@ch3-data-ops 基于 HCCL 通信库现有算法实现原理列出基本原子操作。节点内有 7 种操作，节点间有 11 种操作。其中 TxAsync、TxAck 和 RxAck 在两类场景中均有使用，按操作名统计共 15 种。

#captab(
  caption: [集合通信基本原子操作的分类与计时依据],
  label: <ch3-data-ops>,
  columns: (15%, 22%, 33%, 30%),
  align: (col, row) => if col == 3 and row > 1 { left } else { center },
  cell-inset: (x: 0.35em, y: 0.4em),
)[
  | 操作类别 | 节点内操作 | 节点间操作 | 耗时依据 |
  | --- | --- | --- | --- |
  | 数据传输 | TxAsync | TxAsync、RxAsync | 数据块长度与链路带宽 |
  | 内存拷贝 | MemCopy | — | 数据块长度与链路带宽 |
  | 规约计算 | HcclReduceAsync | TxWithReduce | 数据块长度与链路带宽 |
  | 发出通知 | Post、TxAck | #box[TxAck、TxDataSignal \ PostFin、PostFinAck] |  固定同步开销 |
  | 等待通知 | Wait、RxAck | #box[RxAck、RxDataSignal \ WaitFin、WaitFinAck] | 通知到达时刻 |
]

以一次跨机点对点通信为例，Rank 0 需要使用 RDMA 链路给Rank 1发送数据。Rank~1 给Rank~0发送同步信号时需要在Rank 0 的流上执行 RxAck操作，同时在Rank 1的流上执行TxAck操作，后续的数据发送和发送完成后的同步也都需要同时在Rank 0 和Rank 1上执行对应的原子操作。@ch3-bcast-pair 给出了该次点对点通信过程中Rank 0和Rank 1需要执行的操作。图中纵向箭头表示流内执行顺序，横向箭头表示数据或信号的传递方向。

#capfig(
  broadcast-pair,
  caption: [Rank 0 给 Rank 1 跨机发送消息的原子操作执行过程],
  label: <ch3-bcast-pair>,
)

=== 内存拷贝与数据传输开销

节点内的 MemCopy 可根据源 Rank 和目的 Rank 是否相同分为两类。两者相同时，数据在本卡的不同缓冲区之间拷贝。两者不同时，由源Rank发起从对端缓冲区读取数据或将本地数据拷贝至对端缓冲区。

跨节点传输时，模型将发送端的 TxAsync 与接收端的 RxAsync 配对，按一次数据传输计时。HcclReduceAsync 和 TxWithReduce 操作分别负责机内和机间的规约操作，规约完成后将数据块放入目的缓冲区内，本文在算法建模阶段仅计算数据搬运耗时，忽略规约计算本身的开销。

设数据块 $e$ 的大小为 $m_e$ 字节，其值在原子操作的 msg\_size 字段给出。记有效带宽为 $B_ell$。在无链路竞争的条件下，由@eqt:ch2-tx 可得单次拷贝或传输的耗时为

$ T_ell (e) = m_e / B_ell, quad m_e > 0. $ <ch3-transfer-time>

建模时，本卡缓冲区之间的拷贝与经 HCCS 的跨卡读写均按节点内有效带宽估算，跨节点传输则采用 RoCE 链路的有效带宽，数据搬运前后的同步开销单独计算。

以@ch2-ring-gather 所示的四卡 Ring AllGather 为例，设每卡输入 1024 个 INT8 元素，Rank~0 和 Rank~1 位于不同服务器。初始化时，Rank~0 执行 MemCopy，将数据块 $D_0$ 从输入缓冲区拷贝至本卡的 CCL\_Out，随后在第一轮通信中将 $D_0$ 发送给 Rank~1。两次操作搬运的数据量均为 1024 字节。

本例取节点内和节点间的有效带宽分别为 #box[28~GB/s] 和 #box[25~GB/s]，忽略两条路径的固定时延，由@eqt:ch3-transfer-time 得

$
  T_"MemCopy" (D_0) &= frac(1024, 28 times 2^30) times 10^6 thin "μs" approx 0.034 thin "μs", \
  T_"TxAsync" (D_0) &= frac(1024, 25 times 2^30) times 10^6 thin "μs" approx 0.038 thin "μs".
$ <ch3-ring-copy-tx>

因此可以得出卡内MemCopy耗时为0.034~μs。卡间 TxAsync的耗时为0.038~μs，卡间通信时Rank 0的 TxAsync和Rank 1 的 RxAsync都花费了0.038~μs。 $D_0$ 拷贝完成后才能发送，因此$D_0$ 的搬运耗时约为 #box[$0.034+0.038=0.072$~μs]。

=== 同步信号开销与依赖等待时间
#import "figures/chapter3.typ": mesh-wait-timeline

相邻两轮通信通常复用同一块缓冲区。发送端过早写入会覆盖上一轮仍在使用的数据，接收端过早读取则可能得到错误的数据块。集合通信算法通常需要在数据搬运前后设置同步点。@ch3-sync-ops 列出了各类同步操作的作用及本文采用的计时方式。表中 $delta$ 表示一次同步操作的固定开销，在本文的例子中同步固定开销取 10~μs。

#captab(
  caption: [各类同步操作的作用与计时方式],
  label: <ch3-sync-ops>,
  columns: (33%, 44%, 23%),
  align: (col, row) => if col == 1 and row > 1 { left } else { center },
  cell-inset: (x: 0.35em, y: 0.45em),
)[
  | 操作名 | 同步条件及作用 | 计时方式 |
  | --- | --- | --- |
  | Post | 通知同一卡上的其他流继续执行 | $delta$ |
  | Wait | 等待其他流发出的同步信号 | 由通知到达时刻确定 |
  | TxAck | 通知对端可以开始数据传输 | $delta$ |
  | RxAck | 等待对端缓冲区准备就绪 | 由通知到达时刻确定 |
  | TxWaitDone、TxDataSignal | 通知对端Rank已经完成数据传输 | $delta$ |
  | RxWaitDone、RxDataSignal | 等待对端Rank完成数据传输 | 由通知到达时刻确定 |
]

以@ch3-bcast-pair 为例，Rank~0 执行 RxAck 时等待 Rank~2 的接收缓冲区就绪，执行 TxWaitDone 时通知对端本地发送已经完成，执行 WaitFinAck 时等待 Rank~2 的接收确认。发送通知和接收通知均需要按照通知类型和通知方向进行匹配。


本文将通知发送的耗时记为固定值$delta$，通知接收的耗时按照@eqt:ch3-wait-all 中的公式计算。假设第 $j$ 条前驱流在 $t_j$ 时刻开始执行 Post，则对应通知在 $a_j=t_j+delta$ 时刻到达。设后继流在 $t_w$ 时刻执行 Wait，需收齐的通知集合为 $J$，最后一条通知的到达时刻 $a_"max"$ 及依赖引起的阻塞时间分别为：

$ a_"max" = max_(j in J) a_j, quad T_"wait" = max(0,a_"max"-t_w). $ <ch3-wait-all>

以@ch3-mesh-trace 中 Rank~0 的主从流同步为例。@ch3-mesh-wait 以主流完成首次 Post 的时刻（10.034~μs）为时间起点。

#capfig(
  {
    import "figures/chapter2.typ": ink, blue, local-fill, remote-fill
    let key(fill, pen, body) = grid(
      columns: (14pt, auto), column-gutter: 4pt, align: horizon,
      rect(width: 14pt, height: 8pt, fill: fill, stroke: 0.6pt + pen),
      text(size: 9.5pt, fill: ink, body),
    )
    stack(dir: ttb, spacing: 6pt,
      mesh-wait-timeline,
      stack(dir: ltr, spacing: 20pt,
        key(local-fill, blue, [向对端发送通知]),
        key(blue, blue, [向本卡其他流发送通知]),
        key(remote-fill, rgb("#855620"), [等待通知]),
      ),
    )
  },
  caption: [四卡 Mesh AllGather 中 Rank 0 的主从流同步时序],
  label: <ch3-mesh-wait>,
)

主流在 $t_w = 0$ 时开始执行 Wait。此时，三条从流分别开始与对端同步。本例中，每条从流上的 TxAck 和 RxAck 各耗时 10~μs，因此三条从流均在 20~μs 时开始执行 Post。取 $delta = 10 thin "μs"$，由@eqt:ch3-wait-all 得

$ a_"max" = (20 + 10) thin "μs" = 30 thin "μs", quad T_"wait" = max(0, 30 - 0) thin "μs" = 30 thin "μs". $ <ch3-mesh-wait-time>

三条通知并行传递，所需的 10~μs 已计入主流的 30~μs 等待时间。随后，主流执行 Post的同时三条从流的执行 Wait ，此时图示同步过程共耗时 #box[$(30 + 10) thin "μs" = 40 thin "μs"$]。

== 集合通信算法建模组件设计与实现

在对算法建模时，需要根据算法的执行过程确定每轮的收发对象和数据量，再按各卡的执行顺序插入规约、拷贝及同步操作，本节将分析集合通信算法建模组件的工作流程,并基于Ring AllReduce和RHD AllReduce两个例子讲解集合通信建模过程。

=== 集合通信算法建模工作流程

*（1）通信域解析与算法分发*

建模组件通过统一入口 algo\_operator 接收算子调用。多机通信时，通信域参数 group 的每个子列表给出一台服务器上参与通信的全局卡号。在初始化时，将通信域按照Rank在列表中的顺序展开，得到通信域 $G=(g_0,g_1,dots,g_(p-1))$，并按算子名称调用相应的算法拆分函数，如果调用时未指定算法则为集合通信自动选择算法。

*（2）数据分片与收发量计算*

根据数据类型确定每个元素的字节数 $b$，将其与输入元素个数 $c$ 相乘，得到单卡输入量 $M=c b$。设分片数为 $q$，Ring 取 $q=p$，RHD 按参与递归交换的卡数取 #box[$q=2^floor(log_2 p)$]。两个函数均将分片长度向上对齐到 128 字节的整数倍，再依次从剩余数据中截取分片。记对齐后的片长为 $L$，第 $j$ 号分片的实际长度为 $l_j$，则

$ L = 128 ceil(frac(M,128 q)), quad l_j = min(L, max(0,M-j L)), quad 0 <= j < q. $ <ch3-slice-length>

由@eqt:ch3-slice-length 可知，对齐只改变分片边界，各片长度之和仍为 $M$。例如，4000 字节分为四个分片时，前三片各占 1024 字节，第四个分片占 928 字节。当 $M=4096$时，四个分片等长，起始偏移依次为 0、1024、2048 和 3072 字节。组件按每轮发送和接收的片号计算片长，将对应的分片字节数写入相应操作的 msg\_size 字段。后续以 $x_(i,j)$ 表示 Rank $i$ 的第 $j$ 号输入分片，以 $y^((j))$ 表示各卡第 $j$ 号分片的求和结果。

*（3）原子操作的生成与编排*

建模组件为每个 Rank $i$ 维护操作列表 rank\_ops$[i]$ 和序号计数器 $k_i$。每条记录的 index 取 $k_i$ 的当前值，stage 和 phase 分别取当前阶段号和轮次号。$k_i$ 从 0 开始，每追加一条记录便加 1，进入下一轮时沿用上一轮结束时的计数值。

假设 Rank $i$ 要在一轮通信中从 Rank $s$ 接收数据，并向 Rank $d$ 发送数据，接收和发送的分片编号集合分别为 $J_r$ 和 $J_t$。建模流程如@ch3-expand-round 所示，先按本卡主流的执行顺序构造序列 $A$，再逐项生成操作记录。序列中每一项 $(T,u,v,m)$ 依次给出操作类型、源 Rank、目的 Rank 和有效数据字节数。

#block(breakable: false)[
  #algorithm(
    title: [原子操作生成与编排过程],
    horizontal-offset: 3.4em,
    line-numbers-format: n => if n == 1 { [*输入*] } else if n == 2 { [*输出*] } else { [#(n - 2):] },
    {
      Line[本卡 $i$，源卡 $s$，目的卡 $d$，片号集合 $J_r$、$J_t$，各片长度 $l_j$，接收确认标志 $a$]
      Line[每个Rank的操作列表 rank\_ops$[i]$、计数器 $k_i$ 和原子操作序列 $Q$]
      Line[$m_r <- sum_(j in J_r) l_j$，$m_t <- sum_(j in J_t) l_j$]
      Assign[$A$][$⟨("TxAck", i, s, 0), ("RxAck", d, i, 0)⟩$ #h(1fr)  通知 $s$ 并等待 $d$ 就绪]
      Line[向 $A$ 依次追加 $("TxAsync", i, d, m_t)$ 和 $("RxAsync", s, i, m_r)$ #h(1fr)  异步收发]
      Line[向 $A$ 依次追加 $("RxWaitDone", s, i, 0)$ 和 $("TxWaitDone", i, d, 0)$ #h(1fr)  收发完成同步]
      For([$(T,u,v,m) in A$], {
        Assign[$o$][$"Operation"(k_i, "stage", "phase", T, u, v, m)$]
        Line[将 $o$ 追加至 rank\_ops$[i]$]
        Assign[$k_i$][$k_i+1$]
        Line[将 $(i,o)$ 追加至 $Q$]
      })
    },
  ) <ch3-expand-round>
]

以 4000 字节的输入为例，设 Rank $i$ 从 Rank $s$ 接收第 2、3 号分片，向 Rank $d$ 发送第 0、1 号分片。此时，RxAsync 的接收量为 #box[$m_r=1024+928=1952$ 字节]，TxAsync 的发送量为 #box[$m_t=2048$ 字节]。本轮共生成 $6$ 条原子操作记录。

该例子仅使用主流masterStream完成通信，对于使用多条流的算法，需要记录同步通知的本地流和对端流。例如，Pipeline 的主流对多个从流执行 Post 时，将各条从流的名称写入 stream\_remote，并为每条从流分别生成一条等待主流通知的 Wait，调度时根据各从流到达同步点的时刻分别计算等待时间。

输出操作序列时，将执行卡编号 $i$、源编号 $u$ 和目的编号 $v$ 分别映射为 $g_i$、$g_u$ 和 $g_v$，将每张卡的原子操作列表存入结果的 ranks 字段，然后将结果写入 JSON 文件供后续仿真阶段调用。

=== Ring AllReduce 的分阶段操作序列生成

以四卡Ring AllReduce为例，各卡的输入分片按起始字节偏移从小到大依次记为 $D_0$、$D_1$、$D_2$ 和 $D_3$。用 $x_(i,j)$ 表示 Rank $i$ 的输入分片 $D_j$，用 $y^((j))$ 表示各卡分片 $D_j$ 的规约结果，其中 $0 <= j < 4$。

Ring AllReduce 算法的执行过程可划分为三个阶段：
（1）Ring ReduceScatter；
（2）阶段同步与本地数据拷贝；
（3）Ring AllGather。


四张卡按照 $0 arrow.r 1 arrow.r 2 arrow.r 3 arrow.r 0$ 的顺序构成逻辑环。
其中，Rank~0 始终向 Rank~1 发送数据，并从 Rank~3 接收数据。
各轮操作的执行顺序及数据收发关系如 @ch3-ring-phases 所示，phase值为-1表示该操作不计入算法数据收发轮次。

#captab(
  caption: [四卡 Ring AllReduce 中 Rank 0 的操作序列与数据收发关系],
  label: <ch3-ring-phases>,
  columns: (14%, 11%, 11%, 22%, 21%, 21%),
  cell-inset: (x: 0.25em, y: 0.36em),
)[
  | index | stage | phase | 操作内容 | 发送分片 | 接收分片 |
  | --- | --- | --- | --- | --- | --- |
  | 0–5 | 0 | 1 | ReduceScatter | $D_3$ | $D_2$ |
  | 6–11 | 0 | 2 | ReduceScatter | $D_2$ | $D_1$ |
  | 12–17 | 0 | 3 | ReduceScatter | $D_1$ | $D_0$ |
  | 18–21 | 0 | $-1$ | 阶段同步 | — | — |
  | 22 | 1 | $-1$ | 本地拷贝 | — | — |
  | 23–28 | 2 | 4 | AllGather | $D_0$ | $D_3$ |
  | 29–34 | 2 | 5 | AllGather | $D_3$ | $D_2$ |
  | 35–40 | 2 | 6 | AllGather | $D_2$ | $D_1$ |
]

*（1）Ring ReduceScatter*

根据环形通信关系，Rank~0 首先要向 Rank~3 发出 TxAck，并通过 RxAck 等待 Rank~1 就绪，生成index为 0 和 1 的记录。

通信首轮Rank $i$ 发送分片 $D_(j_t)$，接收分片 $D_(j_r)$，其中 #box[$j_t=(i+p-1) mod p$]，#box[$j_r=(i+p-2) mod p$]。因此Rank~0 需要发送分片 $D_3$，接收分片 $D_2$。

index 2 的操作是Rank 0执行 TxWithReduce 将 $x_(0,3)$ 发往 Rank~1，接收端将其与 $x_(1,3)$ 规约。对端的Rank~1此时需要执行RxAsync来接收这块分片，这两条操作记录的 src 为 0，dst 为 1，msg\_size 为 1024。Rank~0 的index 为 3 的操作则是从 Rank~3 接收 $x_(3,2)$ 的 RxAsync，其 src 为 3，dst 为 0。数据接收完成后需要执行 RxWaitDone 和 TxWaitDone 确认环上左右两侧的数据接收和发送都已经完成，这两个操作对应index 4 和 5。

进入下一轮后，需要将 $j_t$ 和 $j_r$ 各减 1 后对 $p$ 取模。第二轮，Rank~0 发送分片 $D_2$ 的部分和 #box[$x_(3,2)+x_(0,2)$]，接收分片 $D_1$ 的部分和 #box[$x_(2,1)+x_(3,1)$]。第三轮，Rank~0 将本地的 $x_(0,1)$ 加入该部分和后发往 Rank~1，同时从 Rank~3 接收分片 $D_0$ 的部分和 #box[$x_(1,0)+x_(2,0)+x_(3,0)$]，与本地的 $x_(0,0)$ 规约后得到 $y^((0))$。

每一轮为各卡生成两组同步通知发送和同步通知接收操作以及数据接收和数据发送操作，共计6条原子操作记录，然后循环 $p-1$ 轮。

#block(sticky: true)[#h(2em)*（2）阶段同步与本地数据拷贝*]

ReduceScatter结束后，Rank~0 依次执行 TxAck、RxAck、TxDataSignal 和 RxDataSignal，与两侧邻卡同步。取各卡完成该阶段的最晚时刻作为ReduceScatter的结束时刻。Rank~0 执行index 22 的 MemCopy，将已完成规约的 $y^((0))$ 拷贝到CCL\_Out缓冲区。序号 18 至 22 的同步与拷贝操作均不占用通信轮次，phase 记为 $-1$。

#block(sticky: true)[#h(2em)*（3）Ring AllGather*]

本地拷贝完成后，Rank $i$ 需要向右侧邻卡发送 $y^((i))$，同时接收左侧邻卡的规约结果。首轮的发送片号为 $j_t=i$，接收片号为 #box[$j_r=(i+p-1) mod p$]。由于AllGather阶段无需执行规约，发送操作由 TxWithReduce 改为 TxAsync。

本例中，AllGather 的 Stage 为 2，phase 从 4 继续编号。第四轮，Rank~0 先通过 TxAck 向 Rank~3 发送就绪通知，再通过 RxAck 等待 Rank~1 就绪，原子操作记录的 index 分别为 23 和 24。Rank 0 中 index 25 的 TxAsync 将 $y^((0))$ 发往 Rank~1，index 26 的 RxAsync 从 Rank~3 接收 $y^((3))$，两条记录的 msg\_size 均 1024。随后，Rank~0 依次执行 RxWaitDone 和 TxWaitDone，确认本轮收发完成，对应index为 27 和 28。

进入下一轮时，将 $j_t$ 和 $j_r$ 各减 1 后对 $p$ 取模，即本轮的发送的数据分片为上一轮的接收的数据片。第五轮，Rank~0 将 $y^((3))$ 转发给 Rank~1，并从 Rank~3 接收 $y^((2))$。第六轮，Rank~0 将 $y^((2))$转发给Rank 1，从Rank 3接收 $y^((1))$。最终Rank~0 将三轮收到的分片依次写入 CCL\_Out 缓冲区中偏移量为 3072、2048 和 1024 字节的位置，与本地保留的 $y^((0))$ 组成完整的规约结果。

Ring ReduceScatter和Ring AllGather两个通信阶段都执行了 $p-1$ 轮，每卡每轮生成 6 条原子操作记录，然后计入 4 条阶段同步记录和 1 条本地拷贝记录，最终本例中每卡共生成 41 条原子操作记录。

=== RHD AllReduce 的分阶段操作序列生成
#import "figures/chapter3.typ": allreduce-slice-paths

假设RHD算法中参与递归交换的Rank个数为q，参与通信的Rank个数为p，当p不为2的整数次幂时，时，算法先将前 $2(p-q)$ 个 Rank 两两配对。奇数号 Rank 将全部输入发给配对的偶数号 Rank 参与规约，待规约结束后再接收其回传的完整结果。以下四卡算例无需合并和回传阶段。

设 $q=2^k$，阶段内的轮次号为 $t$，$0 <= t < k$。折半和倍增阶段的步长分别为 $h=2^(k-1-t)$ 和 $h=2^t$。每轮按步长 $h$ 对分片序列分组，Rank $i$ 负责从下标 #box[$h floor(i/h)$] 开始的 $h$ 个连续分片。例如，当 $h=2$ 时，四个分片分为 $(D_0,D_1)$ 和 $(D_2,D_3)$ 两组。折半时，Rank $i$ 发送对端负责的分片组，接收本卡负责的分片组。倍增时两组的收发方向互换。@ch3-rhd-phases 列出了 Rank~0 各轮的操作序号及收发的分片，数据量按单个方向统计。

#captab(
  caption: [四卡 RHD AllReduce 中 Rank 0 的操作序列与数据收发关系],
  label: <ch3-rhd-phases>,
  columns: (12%, 9%, 10%, 10%, 13%, 14%, 14%, 18%),
  cell-inset: (x: 0.15em, y: 0.36em),
)[
  | index | stage | phase | 步长 | 对端 Rank | 发送分片 | 接收分片 | 数据量/B |
  | --- | --- | --- | --- | --- | --- | --- | --- |
  | 0–6 | 0 | 1 | 2 | 2 | $D_2$、$D_3$ | $D_0$、$D_1$ | 2048 |
  | 7–13 | 0 | 2 | 1 | 1 | $D_1$ | $D_0$ | 1024 |
  | 14 | 1 | $-1$ | — | — | — | — | — |
  | 15–20 | 2 | 3 | 1 | 1 | $D_0$ | $D_1$ | 1024 |
  | 21–26 | 2 | 4 | 2 | 2 | $D_0$、$D_1$ | $D_2$、$D_3$ | 2048 |
]

*（1）递归折半*

第一轮步长为 2，Rank~0 与 Rank~2 配对，Rank~1 与 Rank~3 配对。Rank~0 向 Rank~2 发送 $x_(0,2)$ 和 $x_(0,3)$，同时接收 $x_(2,0)$ 和 $x_(2,1)$。此时可以将将相邻两片的数据片合并，生成一条 2048 字节的 TxAsync 和一条等长的 RxAsync。index 2 的TxAsync记录中，src 为 0，dst 为 2。

HCCL中的 RHD 实现将发送与规约分开处理，先执行index为2的TxAsync和index为3的RxAsync之后，将数据在本地完成规约计算，对应的index 为 4 的 HcclReduceAsync的，其中，HcclReduceAsync 的源和目的均为本卡，处理 2048 字节。此时得到分片 $D_0$、$D_1$ 的部分和，即 #box[$x_(0,0)+x_(2,0)$] 和 #box[$x_(0,1)+x_(2,1)$]。

#block(breakable: false)[
  第二轮步长减为 1。Rank~0 向 Rank~1 发送分片 $D_1$ 的部分和 #box[$x_(0,1)+x_(2,1)$]，接收分片 $D_0$ 的部分和 #box[$x_(1,0)+x_(3,0)$]。 然后Rank~0 将接收的部分和与本地保留的部分和相加，得到

  $ y^((0)) = (x_(0,0)+x_(2,0)) + (x_(1,0)+x_(3,0)). $ <ch3-rhd-sum>
]

*（2）本地拷贝和递归倍增*

Rank~0 通过index 14 的 MemCopy 将 1024 字节的 $y^((D_0))$ 拷贝至CCL\_Out缓冲区，以供后续递归倍增阶段其他Rank读取。

第三轮，Rank~0 向 Rank~1 发送 $y^((0))$，接收 $y^((1))$。第四轮，Rank~0 将 $y^((D_0))$ 和 $y^((D_1))$ 合并发给 Rank~2，接收 $y^((D_2))$ 和 $y^((D_3))$。递归倍增阶段不需要执行规约操作，因此每轮生成 6 条原子操作记录。RHD 算法的每个阶段的数据收发轮次比Ring算法更好，因此执行的操作也更少，共生成 27 条原子操作记录

=== HCCL 常用算法建模支持

如@ch3-algorithm-support 所示，当前算法建模组件已支持 7 类 HCCL 集合通信算子，并对这 7 类算子中的共计 37 个集合通信算法实现了原子操作建模，现已覆盖大模型分布式训练下的所有典型场景。

#captab(
  caption: [已实现建模的 HCCL 集合通信算法及典型应用场景],
  label: <ch3-algorithm-support>,
  columns: (17.5%, 52%, 9%, 21.5%),
  align: (col, row) => if col in (1, 3) and row > 1 { left + horizon } else { center + horizon },
  cell-inset: (x: 0.4em, y: 0.5em),
)[
  | 算子 | 支持的算法 | 算法数 | 典型应用场景 |
  | --- | --- | --- | --- |
  | AllReduce | Ring、RHD、NHR、NB、Mesh~OneShot、Mesh~OpBase、Pipeline、AHC | 8 | 数据并行梯度同步 |
  | ReduceScatter | Ring、RHD、NHR、NB、Mesh、Pipeline、AHC | 7 | 梯度分片规约 |
  | AllGather | Ring、Double~Ring、Ring~Concurrent~Direct、Mesh~Direct、RHD、NHR、NHR~V1、NB、Pipeline、AHC | 10 | 重组参数或激活值 |
  | Broadcast | Star、OneShot、Ring、RHD、NHR、NB~Binary | 6 | 同步模型初始参数 |
  | Reduce | Ring、RHD | 2 | 汇总各卡统计量 |
  | Scatter | Mesh、Ring、NHR | 3 | 分发不同数据分片 |
  | AllToAll | Pairwise | 1 | 专家并行数据交换 |
]

以AllGather为例，Ring、RHD、NHR 和非均衡 Bruck（Nonuniform Bruck，NB）算法用于不同场景下的机间通信。机内通信根据机内拓扑使用Mesh Direct算法或Double Ring算法，单机双卡可采用 Mesh OneShot 直接交换数据。多机多卡通信时，可以使用Pipeline 算法让机内 Mesh 与机间 Ring 重叠执行提高通信效率。

在数据并行中，若每卡更新全部参数，可通过 AllReduce 同步梯度。若各卡需要完成梯度更新，则先通过 ReduceScatter 将梯度规约到负责相应分片的卡上，待各卡完成本地梯度更新后，再通过 AllGather 收集参数分片。Broadcast、Scatter 和 Reduce 可以以指定 Rank 为根的数据分发与汇总，专家并行中的数据分发与收集可采用 AllToAll 完成。因此，当前实现建模的通信算子和算法已覆盖大模型分布式训练中的大部分通信场景。

== 算法建模组件实验验证与结果分析

本节首先基于 HCCL 算法分析器，验证了建模组件生成的逐卡原子操作序列及其同步依赖正确性。随后，实验比较了不同通信参数下的集合通信算法的预估耗时，并分析了算法建模组件的复杂度。

=== 基于 HCCL 算法分析器的建模正确性验证

HCCL 提供了算法分析器，可离线模拟单个集合通信算子的执行过程，获取各 Rank 的任务序列，并检查数据搬运和规约结果是否符合算子语义。同一算子采用不同算法时，各 Rank 的收发对象和操作顺序不同。因此，本文通过低层测试（Low Level Test，LLT）用例调用算法分析器，以 HCCL 执行指定算法时的执行过程为基准，验证算法建模结果中原子操作拆分的正确性。

实验覆盖@ch3-algorithm-support 所列 7 类算子的全部 37 种算法，涉及单机多卡、多机单卡和多机多卡三种通信场景。本文在算法分析器调用的 HCCL 算法模板源码中插桩，记录各 Rank 发起数据传输、内存拷贝、规约计算和同步操作的先后顺序及调用参数。对每组用例，保持通信拓扑、通信域、算子类型、算法、数据类型和元素个数一致，分别运行 LLT 用例和建模组件，获取算法分析器日志和算法建模时输出的原子操作系列。

比对时，按照Rank上单挑流为单位整理出原子操作序列，逐项核对操作类型、源 Rank、目的 Rank 和数据量，然后比较同一 Rank 上不同流发起操作的时序与算法分析器日志是否一致。

以@ch3-mesh-trace 中的四卡 Mesh AllGather 为例，每卡输入 1024 个 INT8 元素。@ch3-llt-match 列出了 Rank~0 的部分日志记录及其对应的原子操作。主流完成本地拷贝后，向三条从流发出通知。日志中 MainRecordSub 的 size 为 3，表示接收通知的从流数，对应模型中序号为 1 的 Post 操作。三条从流分别与对端完成同步后，再向主流发出通知，此时通知方向与首次同步相反。

#captab(
  caption: [四卡 Mesh AllGather 中 Rank 0 的部分算法分析器日志与建模结果],
  label: <ch3-llt-match>,
  columns: (33%, 10%, 16%, 41%),
  align: (col, row) => if col in (0, 3) and row > 1 { left } else { center },
  cell-inset: (x: 0.4em, y: 0.38em),
)[
  | 算法分析器日志记录 | index | 原子操作 | 操作内容 |
  | --- | --- | --- | --- |
  | MainRecordSub size=3 | 1 | Post | 主流通知 $S_0$、$S_1$ 和 $S_2$ |
  | SubWaitMain size=3 | 2 | Wait | 三条从流各自等待主流通知 |
  | src:0 dst:2 TxAck | 5 | TxAck | $S_1$ 向 Rank~2 发送就绪信号 |
  | src:2 dst:0 RxAck | 6 | RxAck | $S_1$ 等待 Rank~2 的就绪信号 |
  | SubRecordMain size=3 | 9 | Post | 三条从流各自通知主流 |
  | MainWaitSub size=3 | 10 | Wait | 主流等待三条从流的通知 |
]

@ch3-llt-results 按算子汇总了 LLT 对照实验结果。对于 AllReduce 和 AllGather 的 RHD 算法，额外增加了参与卡数非2的整数次幂的正确性验证，最终所有算法总计39次实验。

#captab(
  caption: [各类集合通信算子的原子操作序列比对结果],
  label: <ch3-llt-results>,
  columns: (17.5%, 16.5%, 47%, 19%),
  align: (col, row) => if col == 2 and row > 1 { left + horizon } else { center + horizon },
  cell-inset: (x: 0.35em, y: 0.32em),
)[
  | 算子 | 参与卡数 | 集合通信算法 | 匹配项数/总项数 |
  | --- | --- | --- | --- |
  | AllReduce | 2、4、6 | Ring、RHD、NHR、NB、Mesh~OneShot、Mesh~OpBase、Pipeline、AHC | 9/9 |
  | ReduceScatter | 3、4、6、9 | Ring、RHD、NHR、NB、Mesh、#box[Pipeline、AHC] | 7/7 |
  | AllGather | 4、5、6 | Ring、Double~Ring、Ring~Concurrent~Direct、Mesh~Direct、RHD、NHR、NHR~V1、NB、Pipeline、AHC | 11/11 |
  | Broadcast | 4、7、8、15 | Star、OneShot、Ring、RHD、#box[NHR、NB~Binary] | 6/6 |
  | Reduce | 4 | Ring、RHD | 2/2 |
  | Scatter | 4、8 | Mesh、Ring、NHR | 3/3 |
  | AllToAll | 6、12 | Pairwise | 1/1 |
]

在上述 39 组用例中，实验对比了流上所有原子操作的通信对端、数据量和流间同步依赖以及原子操作之间的时序关系，建模组件生成的原子操作结果与 HCCL 算法分析器的日志记录完全匹配，用例匹配率为 100%。实验结果表明，在所测拓扑和输入参数下，算法建模组件能够准确复现各算法的执行过程。


=== 算法建模实验测试和结果分析
#import "figures/chapter3.typ": allreduce-times

基于算法建模组件可以对集合通信算法的执行耗时进行粗略的估计，为考察减少通信轮次能否缩短算子完成时间，本文分别改变参与卡数 $p$ 和通信数据量 $M$，比较Ring算法和RHD算法的执行时间。

实验采用多机单卡配置，每台服务器有 1 张卡参与通信。参与卡数取 4、8、16、32 和 64，单卡输入量取 64~KB、1~MB、8~MB、32~MB 和 128~MB。每卡输入 $M/2$ 个 FP16 元素。对每组参数，通过 algo\_operator 分别指定 Ring 和 RHD，各生成一次逐卡操作序列，共得到 50 组建模结果。节点内和节点间的有效带宽 $B_0$ 和 $B_1$ 分别取 #box[28~GB/s] 和 #box[25~GB/s]，单次同步通知开销 $delta$ 取 10~μs。

Ring 和 RHD 在每轮通信前后各计一次同步。Ring 在ReduceScatter和AllGather之间有两次同步，RHD 的接收确认操作（#box[DataReceivedAck]）不计入同步次数和耗时。因此，在本实验的通信规模下，Ring 和 RHD 的每卡同步次数 $N$ 分别为 $4(p-1)+2$ 和 $4 log_2 p$。记每卡累计发送的有效数据量为 $V$，本地拷贝及规约时单独搬运的数据量为 $C$。在链路无竞争且同轮收发可并行的条件下，由@eqt:ch3-transfer-time 可得 AllReduce 的预估耗时

$ T = N delta + V/B_1 + C/B_0. $ <ch3-ar-estimate>

@ch3-ar-results 列出了通信轮数、每卡同步次数及各数据量下的预估耗时。

// 复现实验见 experiments/3.4.2/allreduce.py，表中耗时为 results.csv 的 estimate_us。
#captab(
  caption: [不同通信规模和数据量下 Ring 与 RHD 算法的预估耗时（μs）],
  label: <ch3-ar-results>,
  columns: (7%, 9%, 8%, 11%, 12.75%, 12.75%, 12.75%, 13%, 13.75%),
  align: (col, row) => if col >= 4 and row > 1 { right + horizon } else { center + horizon },
  cell-inset: (left: 0.1em, right: 0.5em, y: 0.38em),
)[
  | 卡数 | 算法 | 轮数 | 同步次数 | 64~KB | 1~MB | 8~MB | 32~MB | 128~MB |
  | --- | --- | --- | --- | --- | --- | --- | --- | --- |
  | 4 | Ring | 6 | 14 | 144.517 | 212.277 | 718.215 | 2452.859 | 9391.436 |
  | ^ | RHD | 4 | 8 | 86.273 | 180.364 | 882.910 | 3291.638 | 12926.554 |
  | 8 | Ring | 14 | 30 | 304.880 | 378.081 | 924.652 | 2798.607 | 10294.427 |
  | ^ | RHD | 6 | 12 | 126.928 | 230.849 | 1006.796 | 3667.183 | 14308.731 |
  | 16 | Ring | 30 | 62 | 625.061 | 700.984 | 1267.870 | 3211.481 | 10985.923 |
  | ^ | RHD | 8 | 16 | 167.256 | 276.092 | 1088.739 | 3874.955 | 15019.820 |
  | 32 | Ring | 62 | 126 | 1265.152 | 1342.435 | 1919.479 | 3897.918 | 11811.670 |
  | ^ | RHD | 10 | 20 | 207.420 | 318.714 | 1149.710 | 3998.841 | 15395.364 |
  | 64 | Ring | 126 | 254 | 2545.198 | 2623.161 | 3205.284 | 5201.136 | 13184.544 |
  | ^ | RHD | 12 | 24 | 247.502 | 360.025 | 1200.196 | 4080.784 | 15603.136 |
]

当 $p$ 和 $M$ 相同时，两种算法每卡累计发送的数据量均为 #box[$2(p-1)M/p$]，跨机传输耗时相同。由@eqt:ch3-ar-estimate 可知，两种算法的总耗时差异取决于同步次数和本地数据搬运量。以 8 卡 AllReduce 为例，Ring 和 RHD 每卡分别执行 30 次和 12 次同步，RHD 节省了 180~μs。两种算法均需拷贝 $M/8$ 字节的规约结果。Ring 通过 TxWithReduce 在传输过程中完成规约，RHD 则在递归折半的三轮通信中分别执行一次 HcclReduceAsync，额外搬运的数据量为 #box[$M/2+M/4+M/8=7 M/8$]。

可以使用算法建模组件的耗时预估来分析不同算法在数据量和卡数规模不同情况下的性能差异，@ch3-ar-costs 所示数据分析了数据量和参与卡数对 AllReduce 预估总耗时的影响。如@ch3-ar-costs（a）所示，在 8 卡AllReduce中，RHD 在 64~KB 和 1~MB 两组用例中的预估总耗时较短，Ring 在 8~MB、32~MB 和 128~MB 三组用例中的预估总耗时较短。两种算法的同步次数不随数据量量变化，RHD 节省的同步时间为 180~μs。当单卡输入量由 1~MB 增至 8~MB 时，RHD 额外的本地搬运耗时由 32.768~μs 增至 262.144~μs，超过了节省的同步时间。此后，随着输入量增大，两种算法的耗时差距逐渐扩大。单卡输入量为 128~MB 时，Ring 和 RHD 的总耗时分别为 10294.427~μs 和 14308.731~μs，Ring 较 RHD 缩短 28.05%。

@ch3-ar-costs（b）固定单卡输入量为 32~MB。在 4、8、16 和 32 卡下，Ring 的预估总耗时均短于 RHD。参与卡数由 32 增至 64 时，Ring 的通信轮数由 62 增至 126，总耗时增加 33.43%，而 RHD 的通信轮数为 12，总耗时增加 2.05%。此时 RHD 的总耗时比 Ring 短 1120.352~μs。参与卡数增至 1024 时，Ring 和 RHD 每卡分别执行 4094 次和 40 次同步，因此在大规模卡数场景下RHD算法能将算法轮次降低至指数级，进而减少同步开销，理论性能优于Ring算法。

#capfig(
  allreduce-times,
  caption: [Ring 与 RHD 算法的预估耗时随单卡输入量和参与卡数的变化],
  label: <ch3-ar-costs>,
)

=== 算法建模性能验证和复杂度分析

本节设计了实验验证算法建模执行过程中的时间和内存开销，实验环境为 Intel Core i9-13900HX 处理器和 16~GB 内存，使用 CPython 3.12.16 运行组件。模型采用多机单卡配置，通信数据量为 32~MB，数据类型为 FP16，建模卡数 $p$ 取 64、128、256、512 和 1024。

以 NHR 和 RHD AllGather算法建模为例，实验将每组建模负载循环执行3次，分别串行执行算法建模，收集算法建模执行过程中的耗时和内存占用信息，耗时按照3次执行结果取中位数，耗时统计不含JSON输出时间。记录总数为各 Rank 原子操作序列个数的之和。内存占用以进程从启动到建模结束的峰值内存，包含解释器开销，取 3 次测量的中位数。


#captab(
  caption: [不同卡数规模下 NHR 和 RHD 的 AllGather 算法建模开销],
  label: <ch3-model-cost>,
  columns: (13%, 16%, 13%, 14%, 14%, 15%, 15%),
  align: (col, row) => if col > 0 and row > 2 { right + horizon } else { center + horizon },
  cell-inset: (left: 0.2em, right: 1.1em, y: 0.42em),
  middle-rule: 0.5pt,
  hlines: (2,),
)[
  | 参与卡数 | 记录总数/条 | < | 建模耗时/s | < | 内存占用/MB | < |
  | ^ | NHR | RHD | NHR | RHD | NHR | RHD |
  | 64 | 4672 | 2688 | 0.0190 | 0.0118 | 29.29 | 28.01 |
  | 128 | 10880 | 6272 | 0.0461 | 0.0276 | 35.88 | 31.31 |
  | 256 | 24832 | 14336 | 0.1093 | 0.0636 | 51.64 | 40.62 |
  | 512 | 55808 | 32256 | 0.2695 | 0.1587 | 85.84 | 61.01 |
  | 1024 | 123904 | 71680 | 0.6273 | 0.3703 | 161.64 | 106.07 |
]

设 $p=2^k$，两种算法均执行 $k$ 轮通信。NHR 每卡先生成 1 条本地拷贝记录，每轮为数据收发及相关同步生成 6 条记录，每轮结束时还会生成6条同步记录。RHD 每卡每轮生成 2 条收发记录和 5 条同步记录，以及 1 条接收确认记录，两种算法的原子操作记录总数如@eqt:ch3-ag-records 所示。

$ L_"NHR" = p(12 k+1), quad L_"RHD" = 7 p k. $ <ch3-ag-records>


在第 $j$ 轮（$0 <= j < k$）中，NHR 以 $2^(k-1-j)$ 为步长，将本卡编号与步长的和、差分别对 $p$ 取模，得到发送和接收的对端编号，RHD 将本卡编号与 $2^j$ 按位异或得到对端编号，两种算法均可在常数时间内确定对端，每卡每轮生成固定条数的记录。因此，建模时间复杂度和保存全部记录取决于原子操作记录总数，即NHR和RHD的建模空间复杂度为 $Theta(p log p)$。

如@ch3-model-cost 所示，1024 卡时，NHR 的记录总数为RHD的1.73倍，建模耗时为RHD 的 1.69 倍。两个算法的时间复杂度均为 $Theta(p log p)$，由于NHR算法比RHD算法产生了更多同步操作，因此建模耗时更长。

== 本章小结
本章设计并实现了基于原子操作分解的 HCCL 集合通信算法建模组件，支持 7 类算子共 37 个算法。该组件根据各算法的分片与调度规则生成逐卡原子操作序列，并结合数据搬运开销、流间同步和跨卡收发依赖，预估无链路竞争时的算子耗时。在算法建模正确性验证的 39 次实验中，各卡的操作类型、收发对象、数据量和执行顺序均与 HCCL 算法分析器的日志记录一致。最后设计了实验测试算法建模执行过程的建模耗时和内存占用。

= 大规模昇腾AI集群的网络流量仿真框架设计与实现

由于实际网络中存在链路竞争和网络拥塞的情况，为了得到更精确的算子执行时间，需要在复杂网络环境下对算子执行过程进行网络仿真。本章基于 SimAI 和 NS-3 设计并实现了面向大规模昇腾 910B 和 910C 集群的网络流量仿真框架。该框架从 HCCL 算法建模组件生成的逐卡原子操作序列中提取各 Rank 之间的收发关系，结合集群拓扑和路由信息确定各通信流的传输路径。框架对链路上的数据传输进行逐包仿真，模拟路由转发、流量控制和拥塞控制的过程，进而得到通信算子的执行耗时。

== 仿真原理与框架设计

=== 网络流量仿真框架整体架构
#import "figures/chapter4.typ": comsim-architecture

面向大规模昇腾AI集群的网络流量仿真框架由网络拓扑层、工作负载处理层和网络仿真调度层组成，各层之间的数据传递与事件回调关系如@ch4-architecture 所示。本文在 SimAI 的工作负载调度机制和基于 NS-3 的逐包仿真后端基础上，对昇腾集群实现了逐包级网络流量仿真，并通过 HCCL 算法建模生成的原子操作序列实现了对集合通信算法的仿真。

#capfig(
  comsim-architecture,
  caption: [网络流量仿真框架整体架构],
  label: <ch4-architecture>,
)

*（1）网络拓扑层*

网络拓扑层将组网拓扑转换为仿真节点、链路和转发表。拓扑生成脚本 gen\_topo.py 根据 NPU 型号、每台服务器的卡数、服务器数量和超节点划分，为计算卡和交换机分配节点编号。基于昇腾 910 服务器的机内组网拓扑，脚本在 910B 服务器内建立 HCCS 全互连拓扑，在 910C 超节点内构建两级 HCCS 交换网络拓扑。910B 跨服务器和 910C 跨超节点的通信均经过 RoCE 交换网络。拓扑文件记录各链路的端点编号、带宽、传播时延和误码率。

仿真初始化时，仿真框架调用 SetupNetwork 函数逐条读取每一条物理链路链路，在链路两端建立仿真节点，并在邻接表 nbr2if 中分别记录两个方向的出接口编号和链路属性。在计算每个节点到其他节点的最短路径时，为了更符合实际网络环境下的路由行为，仿真框架将HCCS链路的权重和RoCE链路的权重分别设为 0 和 1，采用 0-1 广度优先搜索计算路由，表示节点之间既存在HCCS链路和RoCE链路时优先使用RoCE链路。

*（2）工作负载处理层*

工作负载处理层负责编排每张卡上需要执行的通信操作、计算和阻塞等操作。对于集合通信操作，该层需要提取HCCL集合通信算法建模组件提供的拆分后的原子操作序列文件，或直接调用算法建模组件的程序并传入通信域和通信参数，生成对应的原子操作系列。

网络初始化后，仿真框架依次调用各卡 Workload 对象的 fire 方法，再进入 NS-3 事件循环。仿真调度函数 iterate 按下标取出当前操作并记录开始时刻。对于计算操作，调度器按指定的 duration\_us 时间推进仿真时间。对于通信操作，调度器将本卡的原子操作序列交给网络仿真调度层，按照原子操作的执行顺序完成仿真。

*（3）网络仿真调度层*

网络仿真调度层负责执行通信算子内部的原子操作。调度器 HcclFlowScheduler 将各原子操作表示为 SingleFlow 对象，按所属执行流分别入队，各个流从各自的队首依次执行。

对于 HCCS 链路，调度器根据拓扑层提供的带宽和时延计算理论耗时，在仿真器中推进指定时间。对于 RoCE 链路，网络后端将数据分包并逐跳转发，此时需要链路和交换机上的的拥塞程度对数据传输耗时的影响。

=== HCCL 算法建模组件集成与工作负载解析

一次集合通信操作算子执行可以看作执行一组对应算法的原子操作系列，仿真框架将每个待执行的计算或通信操作定义为一个操作对象（Op），在其 result 字段中保存所选算法及本卡的原子操作序列。

仿真框架按 Rank 组织工作负载，每个 Rank 对应一个输入文件。给定一张卡的文件名后，框架通过替换其中的 Rank 编号，在同一目录下查找其余各卡的文件。每张卡的 Workload 对象按有效记录的读入顺序将 Op 存入数组，分别使用 op\_num 和 operator\_name 表示操作序号和操作类型。工作负载输入接口以本卡的全局 Rank 为键，将该卡的原子操作序列存入 result 的 rank\_operations 字段，序列中的 index 表示原子操作在本次调用中的调度次序。

对于 CSV 格式的工作负载，接口根据当前卡的全局编号和通信域名称，从通信域划分文件中查找该卡所在的通信组，再通过HCCL算法建模工具中设计的外部接口调用 algo\_operator。算法建模组件按指定算法生成通信域内所有 Rank 的原子操作序列，接口从返回结果中提取当前卡的序列。也可以单独使用算法建模组件生成 JSON 格式的原子操作序列文件，将其作为仿真框架的工作负载输入，直接读取并解析其中的原子操作操作序列。两种输入方式得到的输入值均以 Op 对象在内存中存储。

以反向传播过程中的梯度同步为例，设四台昇腾 910B 服务器各有一张卡参与 RHD AllReduce，通信域为 $G=(0,8,16,24)$，每卡输入量为 4096 字节。假设 0 号卡先后计算两组梯度，分别耗时 12~μs 和 8~μs。由于第二组梯度的计算不依赖第一组梯度的规约结果，0 号卡可在两次计算之间发起非阻塞AllReduce。该卡的工作负载如@ch4-workload-ops 所示。

#captab(
  caption: [0 号卡上梯度计算与非阻塞AllReduce的工作负载示例],
  label: <ch4-workload-ops>,
  columns: (13%, 22%, 30%, 35%),
  align: (col, row) => if col == 3 and row > 1 { left } else { center },
  cell-inset: (x: 0.25em, y: 0.4em),
)[
  | op\_num | operator\_name | 主要参数 | 操作含义 |
  | --- | --- | --- | --- |
  | 0 | computation | duration\_us = 12 | 计算第一组梯度 |
  | 1 | all\_reduce | nonblock = 1 | 发起第一组梯度的全规约 |
  | 2 | computation | duration\_us = 8 | 计算第二组梯度 |
  | 3 | wait | wait\_n = 1 | 等待第一组梯度规约完成 |
]

序号为 0 的计算操作完成后，第一组梯度才可用于规约。执行序号为 1 的 Op 时，Workload 将本卡的原子操作序列交给网络仿真调度层。由于该 AllReduce 的 nonblock 字段为 1，0 号卡发起通信后即可执行序号为 2 的计算操作。

经过 8~μs，第二组梯度计算结束，调度器执行序号为 3 的 wait 操作。此时 wait\_n 的值为 1，指向第一组梯度的 AllReduce。若该通信已完成，调度器直接执行下一条操作，否则，0 号卡需等待本次规约完成后才能继续执行。

=== 基于 SimAI 和 NS-3 的仿真接口设计

在大规模昇腾集群通信中，各数据分片的发送时刻和传输路径，可能会导致网络产生拥塞或丢包等行为，SimAI 通过工作负载调度和调用NS-3网络仿真实现了对网络流量的高精度仿真，但是SimAI基于NCCL通信库开发，无法还原复杂的昇腾集群网络拓扑和网络流量机制， 也无法体现 HCCL 中不同算法的流程编排及主从流并发调度关系。因此本章在SimAI和NS-3两个现有工具的基础上，设计了面向大规模昇腾AI集群的网络仿真框架。

仿真框架通过 SimAI 的网络接口 AstraNetworkAPI 与 NS-3 后端交互。对于 HCCS 传输操作，调度器通过 sim\_get\_time 读取当前仿真时刻 $t$，再通过 sim\_schedule 将估算的传输耗时 $Delta t$ 作为相对时延，以纳秒为单位安排完成事件。NS-3 在 $t+Delta t$ 时刻调用相应的回调函数。在此期间，其他卡上操作仍可继续进行。

对于 RoCE 传输，发送端通过 sim\_send 提交目的 Rank、数据量和消息标签，网络后端根据这些信息发起 RDMA 传输仿真。接收端通过 sim\_recv 登记源 Rank、期望接收的字节数和消息标签。两端分别提供完成回调函数及其参数，执行完成后通知调度器将对应仿真数据放入仿真输出队列。

SimAI 的 NS-3 后端分别处理发送完成和接收完成事件,仿真框架沿用该回调机制。发送侧回调由网卡的发送完成事件触发，发送端收到覆盖该分片全部字节的 RDMA 确认报文后，后端再向接收侧接口报告传输完成。

接口按源 Rank、目的 Rank 和消息标签需要等待对应的接收请求与传输完成信号。若接收请求先到达，接口记录尚需接收的字节数，待后端报告的累计字节数满足请求后触发回调。若后端先报告传输完成，接口暂存已完成的字节数，在接收请求登记时进行匹配。对上述分片，记接收请求的登记时刻为 $t_"reg"$，后端向接收侧报告传输完成的时刻为 $t_"net"$。忽略回调函数自身的处理开销，接收回调的触发时刻为

$ t_"recv" = max(t_"reg", t_"net"). $ <ch4-recv-time>

假设 $A$ 的上行端口发生排队，完成通知由 $t_"net"$ 推迟至 $t_"net" + Delta t_q$，对应卡的接收到达时刻及其他依赖保持不变。由@eqt:ch4-recv-time 可知，若 $t_"net" >= t_"reg"$，接收回调也将推迟 $Delta t_q$。若 $t_"net" < t_"reg"$，则只有当 $Delta t_q$ 超过 $t_"reg" - t_"net"$ 时，接收回调才会推迟，进而影响该卡对该分片的后续操作。

== 集群拓扑生成与路由计算

在真实网络环境中通信时，数据发出后，可能需要经过多条交换机转发才能到达目标卡，具体开销取决于集群中的组网拓扑和路由算法。为确定数据流之间是否存在链路竞争，仿真框架需要先根据组网参数生成物理拓扑，再根据通信双方的位置和链路类型计算对应的下一跳。

=== 集群网络拓扑与带宽收敛比配置

#import "figures/chapter4.typ": roce-topologies, routing-failures

目前，数据中心最常见的组网拓扑有Spine-Leaf、Core-Spine-Leaf、FatTree 和 DragonFly 四种拓扑，对应的交换机互连关系如@ch4-roce-topologies 所示。仿真框架中的拓扑生成组件实现了对这四种拓扑描述文件的自动生成，可作为仿真框架的输入文件。

*（1）Spine-Leaf（两层Clos）* 由叶交换机（Leaf）和脊交换机（Spine）组成。每台 Leaf 均与所有 Spine 相连，接入不同 Leaf 的两张卡可以经任意一台 Spine 通信，从而在两台 Leaf 之间形成多条等长路径。对于数据中心内大量并发的跨服务器通信，增加 Spine 数量可以扩充每台 Leaf 的上行带宽，多个数据流也可经不同的 Spine 并行传输。

#capfig(
  roce-topologies,
  caption: [四种 RoCE 组网拓扑的交换机互连关系],
  label: <ch4-roce-topologies>,
)

*（2）Core-Spine-Leaf（三层 Clos）* 在 Spine 之上增加核心交换机（Core）。当单台 Spine 的端口数不足以连接全部 Leaf 时，数据中心可以将接入网络划分为多个分区，经核心层互连各分区。仿真器在生成Core-Spine-Leaf拓扑时需要在Core层和Spine层分别配置带宽链路和延时等参数。

*（3）胖树（FatTree）* 将边缘交换机（Edge）和汇聚交换机（Aggregation）划分到多个交换机组（Pod）中。同一 Pod 内的 Edge 与汇聚交换机全互连，不同 Pod 中编号相同的汇聚交换机连接同一组 Core。该组网方式适用于将有限的交换机逐级扩展接入规模。

*（4）蜻蜓网络（DragonFly）* 将路由器划分至多个组，组内路由器两两直连，组间传输时通过路由器之间的跨组链路传输。当源路由器没有通向目标的直接链路时，数据可先在组内转发至具有相应出口的路由器然后由该路由器转发数据。该组网方式在大规模组网时能够降低交换机数量、长距离链路数量及组网成本。

拓扑生成脚本 gen\_topo.py 通过参数~#box("--topo")~选择上述四种模板。设集群共有 $S$ 台服务器，每台配置 $m$ 张 NPU。脚本分别为三类 RoCE 链路设置单向带宽 $b_1$、$b_2$、$b_3$ 和传播时延。其中，$b_1$ 对应 NPU 的接入链路，$b_2$ 和 $b_3$ 在分层网络中对应相邻交换层之间的链路，在 DragonFly 中分别对应组内和组间链路。

两种 Clos 模板均按每台服务器 $l$ 台 Leaf 分配接入交换机，全网共有 $S l$ 台 Leaf 和 $a$ 台 Spine。三层模板另设 $c$ 台 Core。FatTree 由偶数参数 $k$ 决定规模，令 $q=k/2$，则每个 Pod 包含 $q$ 台 Edge 和 $q$ 台汇聚交换机，整个网络共 $k$ 个 Pod 和 $q^2$ 台 Core。DragonFly 由组数 $g$、每组路由器数 $r$、每台路由器的全局链路配置数 $h$ 及可接入的服务器数 $d$ 确定。

在计算带宽收敛比时，可按单台交换机的下行总带宽与上行总带宽之比计算各层的理论收敛比。@ch4-fabric-ratios 给出了拓扑参数与收敛比的对应关系。表中 DragonFly 的 $I=d m b_1$ 为单台路由器满配时的入带宽，$B_l=(r-1)b_2$ 和 $B_g=h b_3$ 分别为组内与组间的配置带宽。

#captab(
  caption: [四种拓扑的规模参数与理论带宽收敛比],
  label: <ch4-fabric-ratios>,
  columns: (19%, 46%, 35%),
  align: (col, row) => if col > 0 and row > 0 { left + horizon } else { center + horizon },
  cell-inset: (x: 0.3em, y: 0.42em),
)[
  | 模板名称 | 规模参数与命令行选项 | 计算位置与收敛比 |
  | --- | --- | --- |
  | spineleaf | $l$（-snps），$a$（-snl2） | Leaf：$(m b_1)/(a b_2)$ |
  | corespineleaf | $l$（-snps），$a$（-snl2）， $c$（-snl3） | Leaf ：$(m b_1)/(a b_2)$，Spine：$(S l b_2)/(c b_3)$ |
  | fattree | $k$（-k），$k >= 2$ 且为偶数 | Edge：$(m b_1)/b_2$，汇聚层：$b_2/b_3$ |
  | dragonfly | $g$（-gn），$r$（-rpg），$h$（-lpr），$d$（-spr） | $I/B_l$，$I/B_g$，$I/(B_l+B_g)$ |
]

以两层 Clos 为例，每台服务器的 8 张卡接入同一台 Leaf，全网配置 4 台 Spine。若接入链路与上行链路的带宽均为 200~Gbit/s，则每台 Leaf 的下行总带宽为 1600~Gbit/s，上行总带宽为 800~Gbit/s，收敛比为 2∶1。若 8 张卡同时向其他 Leaf 下的卡发送数据，上行链路只能承载一半的入流量。将 Spine 数量增至 8 台后，收敛比降至 1∶1。

=== 910B 与 910C 组网拓扑的参数化生成

拓扑生成时，先根据 NPU 型号确定 HCCS 的互连方式，再将各卡的 RoCE 接口接入所选的交换网络。设每台服务器的卡数为 $m$，参数 server\_num 为 $s$，supernode\_num 为 $u$。对于 910B，$s$ 表示集群的服务器总数，即 $S=s$。对于 910C，$s$ 表示每个超节点的服务器数，故 $S=u s$。两种集群的 NPU 总数均为 $N=S m$。按从 0 开始的全局卡号连续编号，卡 $i$ 所属的服务器编号为 $j=floor(i/m)$，在 910C 集群中其所属超节点编号为 $floor(j/s)$。

*（1）HCCS 链路生成*

对于 910B，拓扑生成时需要为单台服务器内部每对卡之间建立一条双向链路。对于 910C，参数 -hps 和 -hpsn 分别指定每个节点内的一级交换机（L1）数量 $x$ 和每个超节点内的二级交换机（L2）数量 $y$，然后将各卡连接节点内全部 L1，将节点内的各 L1 连接本超节点内全部 L2，超节点的L2之间不互联。每条双向链路只计一次，两种集群的 HCCS 链路数分别为

$ L_"910B" = S (m(m-1))/2, quad L_"910C" = N x + S x y. $ <ch4-hccs-links>

式中，$N x$ 为 NPU 至 L1 的链路数，$S x y$ 为 L1 至 L2 的链路数，同时910C 集群还需创建 $S x + u y$ 台 HCCS 交换机。

*（2）RoCE 接入与交换机互连*

两种 910 服务器将 NPU 直接接入 RoCE 网络，设各层设备的序号均从 0 开始，写入拓扑文件时再加上该层的起始节点编号。在Clos网络中，服务器 $j$ 上的每张卡均连接第 $j l$ 至第 $(j+1)l-1$ 台 Leaf。因此，两层 Clos 需要建立 $N l$ 条接入链路和 $S l a$ 条 Leaf 至 Spine 的链路。三层 Clos 还需额外建立 $a c$ 条 Spine 至 Core 的链路。

在 FatTree 中，每台 Edge 最多接入 $q$ 台服务器，同一台服务器上的各卡均连接同一台 Edge。服务器 $j$ 对应的 Edge 序号为 $floor(j/q)$，所在 Pod 的序号为 $floor(j/q^2)$。每个 Pod 最多接入 $q^2$ 台服务器，因此拓扑生成时要求 $S <= k^3/4$。拓扑生成时将核心层交换机排成 $q$ 行 $q$ 列，各 Pod 内第 $i$ 台汇聚交换机均与第 $i$ 行的 $q$ 台 Core 相连。

在 DragonFly 中，服务器 $j$ 上的各卡均连接第 $floor(j/d)$ 台路由器，要求 $S <= g r d$。各组内的路由器两两直连。对于组间链路，可根据源组编号、路由器在组内的序号和全局链路序号，通过取模运算确定对端组及路由器。将两个端点编号按从小到大的顺序组成数据对并存入集合，可避免将同一条双向链路重复写入文件。

*（3）拓扑文件生成与 NS-3 接入*

拓扑生成组件依次为 NPU、HCCS 交换机和 RoCE 交换机分配连续的节点编号。仿真框架按顺序读取拓扑文件中的规模信息、交换机编号列表和物理链路列表。每条链路记录给出两个端点的编号、带宽、传播时延及误码率。脚本在链路列表末尾追加本次生成所用的配置参数和理论收敛比，便于复现实验配置。

本文按两种服务器型号和四种模板生成 8 份拓扑文件，每个集群均有 16 台服务器，每台 8 张卡。910C 集群按每 4 台服务器划分为一个超节点，取 $x=y=1$。两种 Clos 均取 $l=1$、$a=4$，三层 Clos 另取 $c=4$。FatTree 取 $k=4$。DragonFly 取 $g=r=4$、$h=2$、$d=1$。各文件中的节点数和链路数如@ch4-topology-counts 所示。

#captab(
  caption: [128 卡集群在四种组网拓扑下的节点数与物理链路数],
  label: <ch4-topology-counts>,
  columns: (18%, 18%, 16%, 12%, 12%, 12%, 12%),
  cell-inset: (x: 0.18em, y: 0.36em),
  middle-rule: 0.5pt,
  hlines: (2,),
)[
  | 网络拓扑 | RoCE 交换机数 | RoCE 链路数 | 910B 集群 | < | 910C 集群 | < |
  | ^ | ^ | ^ | 节点数 | 链路数 | 节点数 | 链路数 |
  | Spine-Leaf | 20 | 192 | 148 | 640 | 168 | 336 |
  | Core-Spine-Leaf | 24 | 208 | 152 | 656 | 172 | 352 |
  | FatTree | 20 | 160 | 148 | 608 | 168 | 304 |
  | DragonFly | 16 | 184 | 144 | 632 | 164 | 328 |
]

Spine-Leaf中，910B集群和910C集群均有 128 条接入链路和 64 条 Leaf 至 Spine 的链路。由@eqt:ch4-hccs-links 可得，910B 机内全互连共需 $448$ 条链路。910C 增加了 20 台 HCCS 交换机，HCCS 链路数降至 $144$ 条。

以@ch4-topology-counts 中的 910C Spine-Leaf 拓扑为例，拓扑文件的首行部分字段记录为“#box[168 8 20 20 336 910C]”，@ch4-topology-header 按写入顺序列出了各字段的含义及取值。

#captab(
  caption: [910C Spine-Leaf 拓扑文件的部分字段说明],
  label: <ch4-topology-header>,
  columns: (25%, 21%, 10%, 44%),
  align: (col, row) => if col == 3 and row > 1 { left + horizon } else { center + horizon },
  cell-inset: (x: 0.25em, y: 0.36em),
)[
  | 字段名 | 含义 | 取值 | 取值说明 |
  | --- | --- | --- | --- |
  | nodes | 节点总数 | 168 | 128 张计算卡和 40 台交换机 |
  | npu\_num\_per\_server | 每台服务器的卡数 | 8 | 0 号服务器上的卡号为 0～7 |
  | hccs\_switch\_count | HCCS 交换机数 | 20 | L1（128～143）和 L2（144～147） |
  | roce\_switch\_count | RoCE 交换机数 | 20 | Leaf（148～163）和 Spine（164～167） |
  | links | 物理链路总数 | 336 | HCCS 链路 144 条，RoCE 链路 192 条 |
  | npu\_type | NPU 型号 | 910C | 超节点内采用两级 HCCS 交换网络 |
]

仿真框架根据hccs\_switch\_count和roce\_switch\_count两个字段的取值划分交换机编号列表。前 20 个（128～147）对应 HCCS 交换机，后 20 个编号（148～167）对应 RoCE 交换机。其余 128 个节点（0～127 号）为 NPU。随后，仿真框架按links字段的值读取循环所有物理链路。

@ch4-link-records 以 0 号卡为例，分别列出两类网络中的接入链路和上行链路。表中第一列根据端点编号标明链路类型，后五列对应的链路信息。在 HCCS 链路中，0 号卡经本机的 L1 交换机 128 连接至本超节点的 L2 交换机 144。在 RoCE 链路中，0 号卡接入 Leaf 交换机 148。该交换机有 4 条上行链路，该Leaf到上联到 164号Spine交换机。

#captab(
  caption: [910C 两层 Clos 拓扑文件中的部分链路记录],
  label: <ch4-link-records>,
  columns: (24%, 12%, 12%, 16%, 21%, 15%),
  cell-inset: (x: 0.2em, y: 0.32em),
)[
  | 链路类型 | 源端点 | 目的端点 | 带宽 | 传播时延 | 误码率 |
  | --- | --- | --- | --- | --- | --- |
  | NPU 至 L1 | 0 | 128 | 224Gbps | 0.000025ms | 0 |
  | L1 至 L2 | 128 | 144 | 224Gbps | 0.000025ms | 0 |
  | NPU 至 Leaf | 0 | 148 | 200Gbps | 0.0005ms | 0 |
  | Leaf 至 Spine | 148 | 164 | 200Gbps | 0.0005ms | 0 |
]

仿真框架在 SetupNetwork 函数读取拓扑文件中的信息，分别创建 NPU、HCCS 交换机和 RoCE 交换机节点，然后逐条读取每条物理链路的信息，调用NS-3后端 QbbHelper 接口在两端注册网络设备，设置链路速率、传播时延及误码率。每条物理链路在邻接表 nbr2if 中生成两个方向的记录，供路由计算时查询相邻节点、链路状态和本端出口。

=== 基于 0-1 BFS 的最短路径生成

为了避免仿真时重复计算路由最优下一条，仿真框架预计算了并存储了所有端点之间的等价最短路径下一跳集合。Dijkstra 算法通常用于非负边权图的最短路径计算，采用堆实现该算法时，每次取出距离最小的节点都需要调整一次堆的状态。仿真框架在计算最短下一跳时利用了昇腾服务器机内和机间选路机制设计实现了基于 0-1 BFS 的最短路径算法，使用双端队列代替堆，省去重复调整堆的开销，可以大幅减小路由算法时间复杂度。

将集群拓扑表示为无向图 $G=(V,E)$，其中 $V$ 包含 NPU 和两类交换机，$E$ 为物理链路集合。若链路 $e$ 是RoCE链路，则令 $w(e)=1$，若链路是 HCCS 链路，令 $w(e)=0$。设 $P$ 为一条候选路径，以有序对表示其代价

$ D(P) = (sum_(e in P) w(e), abs(P)). $ <ch4-path-cost>

式中，$abs(P)$ 为路径的总跳数。按字典序比较两条路径的代价，先比较 RoCE 链路数，相同时再比较跳数。如果可以仅走HCCS链路连通目标Rank则$sum_(e in P) w(e)$的值为0，此时根据$abs(P)$选择跳数最短的路径。例如，910C 同一节点内的两张卡经本机 L1 连通时$sum_(e in P) w(e)$的值为0，跳数为2，经过L1 和 L2 连通时$sum_(e in P) w(e)$的值为0，跳数为4，此时应该选择只经过 L1 作为最短路径。

在昇腾服务器组网中，存在一定的链路连通性限制，仿真框架中的路由算法设计时需要遵循这些机制，例如在@ch4-routing-failures 中， 0 号卡需要将数据发送给8号卡，两张卡处于不同服务器上。

#capfig(
  routing-failures,
  caption: [910B 与 910C 集群中链路故障时的选路约束],
  label: <ch4-routing-failures>,
)

如@ch4-routing-failures（a）所示，910B 的 0 号卡通过 Leaf 交换机接入 RoCE 网络，若该接入链路发生故障或阻塞至不可用，0 号卡仍能通过 HCCS 将数据送至同机的 1 号卡，且 1 号卡可以正常访问 Leaf 。但在一次点对点传输中，NPU 只作为通信端点，不能充当其他 NPU 的转发设备。因此，0 号卡不能使用 1 号卡的 RoCE 出口发出数据，本例中 0 号卡和其他节点的卡没有连通性，因此会触发链路故障，不能正常执行数据通信。

如@ch4-routing-failures（b）所示，910C 的 0 号卡与 8 号卡同属一个超节点。最短路径情况下，数据从 0 号卡出发，依次经过本机 L1、超节点 L2 和对端 L1 到达 8 号卡。若NPU 0到 L2 的链路或 L2 交换机发生故障，此时NPU 0 和 NPU 8 只能通过RoCE链路连通，但在昇腾集群上同属于同一超节点内的NPU之间不允许使用RoCE收发数据，因此此时应该认为NPU 0 到 NPU 8不可达。

这两个例子分别解释了昇腾 910B 和 昇腾 910C 集群上对链路连通性的限制，基于这些机制，需要在路由算法上对昇腾设备做对应的适配。在路由算法计算D(P)的过程中，如果找到更优的D(P)值，应该舍弃掉所有D(P)大于当前路径的候选值，通过这种算法机制可以避免在算法选路时选择有多余转发的路径。

路由计算函数 CalculateRoute 以目的 NPU $t$ 为起点反向搜索，过程如@ch4-zero-one-bfs 所示。记 $D_v=(c_v,h_v)$ 为当前从节点 $v$ 到 $t$ 的最小代价，$F_v$ 为相应的下一跳集合。

#block(breakable: false)[
  #algorithm(
    title: [基于 0-1 BFS 的最短路径计算],
    horizontal-offset: 3.4em,
    line-numbers-format: n => if n == 1 { [*输入*] } else if n == 2 { [*输出*] } else { [#(n - 2):] },
    {
      Line[集群拓扑 $G=(V,E)$，链路状态与权重 $w$，目的 NPU $t$]
      Line[各节点到 $t$ 的最小代价 $D_v$ 及等价下一跳集合 $F_v$]
      Line[对所有 $v in V$，令 $D_v <- (infinity,infinity)$，$F_v <- emptyset$]
      Line[$D_t <- (0,0)$，将 $t$ 加入空双端队列 $Q$]
      While([$Q$ 非空], {
        Line[取出 $Q$ 的队首节点 $u$]
        For([$u$ 经可用链路连接的每个邻居 $v$], {
          Line[$w_(u v) <- w(u,v)$，$D' <- (c_u + w_(u v), h_u + 1)$]
          IfElseChain(
            [$D' < D_v$],
            {
              Line[$D_v <- D'$，$F_v <- {u}$]
              If([$v$ 为交换机], {
                Line[若 $w_(u v)=0$，将 $v$ 插入队首，否则插入队尾]
              })
            },
            [$D'=D_v$],
            { Line[$F_v <- F_v union {u}$] },
          )
        })
      })
    },
  ) <ch4-zero-one-bfs>
]

当发现代价更小的路径时，算法清空原下一跳集合并记录新下一跳，同时更新沿途的路径权重。若 $v$ 为交换机，如果达到该端点的链路为HCCS，则将其插入双端队列队首，如果是RoCE链路，则将其插入双端队列队尾。同一交换机若在后续搜索中找到更小的代价，可以再次入队。除起点外，其他 NPU 端点只更新路由转发路径，不进行入队操作。

完成各目的卡的搜索后，SetRoutingEntries 函数通过 nbr2if 将下一跳转换为本地出端口编号，并按目的地址将候选端口写入网卡和交换机的转发表。在进行后续仿真时，数据包从端点上发出有多条代价相等的下一跳时，采用等价多路径路由（Equal-Cost Multi-Path，ECMP）算法，根据源地址、目的地址、源端口和目的端口的哈希值选取一个出口，这种方法可以确保同一个数据流上的多条数据包可以走同一条路径发送，使得数据包可以有序到达。

== 仿真调度器设计和原子操作仿真

在仿真执行时，框架需要在每个 Rank 上分别调度工作负载中的操作，其中集合通信操作需要以算法建模后的原子操作序列为单位在仿真调度器中调度，并通过完成事件回调推进后续操作。

=== 仿真调度器设计与实现
#import "figures/chapter4.typ": hccl-scheduling

仿真开始时需要读取并解析工作负载，并在 Workload 类中处理负载中的每一条操作，如@ch4-hccl-scheduling（a）所示，Workload 的 iterate 方法按顺序取出待仿真的操作，记录其开始时刻，并根据操作类型确定如何仿真以及何时可以推进下一条操作。对于计算操作，调度器根据 duration\_us 给出的指定时长计入本卡的计算时间并直接推进对应的仿真时间。对于通信操作，调度器调用 Op::issue\_comm 对通信算子中的原子操作进行仿真，若通信为阻塞方式，调度器在收到 Comm\_Finished 事件后才能继续推进后续操作。若通信为非阻塞方式，调度器发起通信后即推进下一条操作。

#capfig(
  hccl-scheduling,
  caption: [工作负载调度与集合通信原子操作的下发过程],
  label: <ch4-hccl-scheduling>,
)

调度器在初始化时根据 wait\_n 将 wait 与目标非阻塞通信关联。若通信先完成，Op::call函数将该通信标记为已完成，随后执行到 wait 时即可跳过该操作。若先执行到 wait，调度器暂停推进本卡的工作负载，目标通信完成时，Op::call 根据操作序号找到对应的 wait 并恢复调度。

@ch4-hccl-scheduling（b）给出了从集合通信参数生成原子操作并下发执行的过程。以 CSV 输入格式为例，工作负载解析函数 run\_hccl\_link 通过 get\_hccl\_p2p 调用框架中集成的算法建模接口 algo\_operator。该接口根据通信域、数据量和所用算法编号确定通信中需要执行的原子操作系列。解析函数从返回结果中提取本卡的操作序列，保留操作序号、阶段、轮次、操作类型、源和目的 Rank、字节数、本地流、对端流及通信协议共 10 个字段并下发至仿真调度器。

仿真调度器对通信操作仿真时，使用 HcclFlowScheduler 类将本卡的原子操作封装为 SingleFlow。对于多流集合通信，调度器按 index 递增的顺序读取记录，根据 stream 列表确定各条操作的所属流，再按 SingleFlow 的 assigned\_stream 字段分别入队。各流同时启动，每条流处理该流队首的操作，当一条流等待通知或传输完成时，其他已就绪的流仍可继续执行，每个操作执行完成后，调度器更新相应流的状态并调度后续操作，直至本卡参与该算子的所有流结束。

=== 原子操作网络仿真实现

调度器根据队首操作的类型使用不同的仿真方法。以 TxAsync 为例，采用 HCCS 时，可以假设链路上不会产生拥塞，直接使用时延带宽模型计算通信耗时，采用 RoCE 时，需要考虑路由和拥塞等因素对通信时间的影响，因此需要基于NS-3网络后端实现仿真。

*（1）数据传输及规约*

数据传输及规约类操作包含本地拷贝、跨卡收发和分片规约等操作。调度器根据原子操作的类型和通信协议选择相应的仿真方法，如@ch4-data-methods 所示。其中，TxAsync 和 RxAsync 分别描述同一数据块在发送端和接收端的操作，在不同的通信链路上采用不同的仿真方法。

#captab(
  caption: [数据传输及规约类操作的仿真方法],
  label: <ch4-data-methods>,
  columns: (12%, 22%, 16%, 50%),
  align: (col, row) => if col == 3 and row > 1 { left } else { center },
  cell-inset: (x: 0.3em, y: 0.4em),
)[
  | 链路 | 原子操作 | 操作含义 | 仿真方法 |
  | --- | --- | --- | --- |
  | HCCS | MemCopy | 缓冲区拷贝 | 分为卡内拷贝和跨卡读写两种情况，按搬运字节数计算时延并注册完成事件 |
  | HCCS | HcclReduceAsync | 本地规约 | 按分片大小计算数据搬运时延，忽略计算时间 |
  | HCCS | TxAsync | 跨卡发送 | 用时延带宽模型计算写入对端缓冲区的耗时 |
  | HCCS | RxAsync | 跨卡接收 | 与对应的 TxAsync 配对，按接收字节数和链路参数计算接收耗时 |
  | RoCE | TxAsync | 异步发送 | 调用 sim\_send 发起 RDMA 传输，在网络上逐包发送，完成后通过 send\_finish 通知发送流 |
  | RoCE | RxAsync | 异步接收 | 调用 sim\_recv记录期望字节数，待 qp\_finish 上记录的字节数满足请求后触发接收回调 |
  | RoCE | TxWithReduce | 发送并规约 | 使用 TxAsync 逐包发送数据，仿真待规约数据的发送过程，然后在本地完成规约 |
]

对于 HCCS 传输，调度器从 msg\_size 字段读取数据量 $m_e$，并从拓扑中获取有效带宽 $B_"HCCS"$ 和固定时延 $L_"HCCS"$。设操作 $e$ 的开始时刻为 $t_s(e)$，数据量以字节为单位，带宽以字节每秒为单位，使用@eqt:ch4-hccs-finish 计算数据传输耗时。

$ t_f(e) = t_s(e) + L_"HCCS" + m_e / B_"HCCS". $ <ch4-hccs-finish>

计算完成后，调度器将 $t_f(e)-t_s(e)$ 换算为纳秒，通过 sim\_schedule 向 NS-3 注册完成事件，完成回调触发时，调度器更新当前流的状态并继续调度下一条操作。

对于 RoCE 传输，调度器分别提交发送请求和接收请求，在 NS-3 后端模拟分包、排队、转发和确认过程。发送端通过 SendFlow 为传输分配源端口，网卡的 GetNxtPacket 函数每次从队列对（Queue Pair）的待发送数据中取出至多 m\_mtu 字节，以字节偏移量作为报文序号。交换机根据路由转发表选择出端口。当多条通信流竞争同一出口时，会触发基于优先级的流量控制（Priority-based Flow Control）引起的暂停发送端的发送能力，当发送队列中的数据量达到一定阈值时，也会触发接收端返回的拥塞通知包（Congestion Notification Packet）降低发送端的最大发送速率。

发送网卡收到覆盖该 QP 全部字节的累计确认后，qp\_finish 上报相应的字节数，确认已经完成全部数据包的发送之后触发回调。

*（2）主从流同步与卡间同步*

主从流之间的通知根据 stream 和 stream\_remote 确定收发双方，跨卡通知则根据源 Rank、目的 Rank 和信号类型进行匹配。@ch4-sync-methods 列出了各类同步操作的仿真方法。

#captab(
  caption: [主从流同步与卡间同步操作的仿真方法],
  label: <ch4-sync-methods>,
  columns: (23%, 22%, 55%),
  align: (col, row) => if col == 2 and row > 1 { left } else { center },
  cell-inset: (x: 0.35em, y: 0.4em),
)[
  | 原子操作 | 同步用途 | 仿真方法 |
  | --- | --- | --- |
  | Post | 发出流间通知 | 经固定时延将目标流的对应寄存器置 1，并唤醒正在等待该通知的流 |
  | Wait | 等待流间通知 | 所有对应寄存器为1时后推进，否则暂停当前流 |
  | TxAck | 发送就绪通知 | 通知对端将就绪信号寄存器置 1。 |
  | RxAck | 等待对端就绪 | 通知对端将就绪信号寄存器置 1 |
  | TxDataSignal | 发出数据信号 | 数据操作完成后，通知对端将数据信号寄存器置 1 |
  | RxDataSignal | 等待数据信号 | 等待本卡的数据信号寄存器置 1 |
  | PostFin | 发出结束通知 | 复用 TxDataSignal 的寄存器，发送结束信号 |
  | WaitFin | 等待结束通知 | 复用 RxDataSignal 的寄存器，等待结束信号 |
  | PostFinAck | 发出完成确认 | 通知对端将完成信号寄存器置 1 |
  | WaitFinAck | 等待完成确认 | 等待本卡的完成信号寄存器置 1 |
  | TxWaitDone | 确认发送完成 | 通知对端将等待信号寄存器置 1 |
  | RxWaitDone | 确认接收完成 | 等待本卡的等待信号寄存器置 1 |
]

仿真器在每条从流上设置一个接收主流通知的布尔寄存器，在主流上为各条从流分别设置一个寄存器。Post 操作 和 HCCS 上的 TxAck 操作 使用固定执行时间 $delta$。若所需通知均已到达，等待时间为 0。若 Wait 操作先执行则需要阻塞该流，等待对端 Post 操作执行完成后主动唤醒该流。

=== 网络仿真数据收集和结果输出

仿真框架为每个 Rank 生成一个以 \_timeline.txt 结尾的时间线文件，按工作负载顺序列出操作序号、名称、开始时刻、结束时刻和持续时间，时间单位为微秒。每个算子发起时，DataSet 在 creation\_tick 中记录当前仿真时刻，每条流结束时，notify\_stream\_finished 将已完成的流数加 1。当该值等于总流数时，DataSet 记录 finish\_tick，两次记录之差即为本卡执行该通信算子的耗时。

为获取各轮通信的开销，HcclFlowScheduler 在执行原子操作时记录各轮的起止时刻，将每个 phase 累计的耗时存入 comm\_phase\_time，随算子完成事件交给 Workload 输出。当启用建域与建链仿真时，还需要在 TCP 网络上对通信域建立和通信链路建立进行仿真，然后在输出的时间线文件中添加建域和建链耗时。

在执行网络仿真过程中时，可以使用 NS-3 后端中的 qp\_finish 时间减去 QP 的创建时间，得到对应的流完成时间。网络后端记录各端口收到 PFC 暂停帧或恢复帧的数量。启用周期采样后，还可以记录交换机出口队列长度、端口平均发送速率以及各 QP 的发送速率和累计拥塞通知数，将这些记录与算子时间线对齐，即可检查各轮通信期间的网络状态。

== 网络流量仿真框架实验测试

为了验证仿真框架的仿真结果准确性和仿真过程中的开销，本节设计实验对比了仿真结果和真机实测数据并进行了误差分析，然后执行了不同规模下的仿真负载来分析仿真执行时的开销。

=== 仿真结果实验验证

本节以 32 卡 AllReduce 为例，使用仿真框架测试了不同算法的执行耗时，并在真实910B集群环境上执行了HCCL验证仿真和真实环境的误差。

*（1）实验环境与工作负载*

实测集群由 4 台服务器组成，每台配备 8 张昇腾 910B4 计算卡。按服务器顺序对 32 张卡连续编号，所有卡组成一个通信域。真机采用 CANN 8.5.2 和 torch 2.7.1，在 HOST 模式下以阻塞方式调用 AllReduce，对 FP32 数据执行求和规约。实验分别调用 Ring、RHD、NHR、NB 和 Pipeline 五种算法，数据量取 1~KB、64~MB、256~MB，共15组实验数据。

仿真框架运行于 Ubuntu 22.04，仿真拓扑和真机实验环境一致，采用4台单机 8 卡 910B 服务器，采用 4 台 Leaf 和 1 台 Spine 组成的Spine Leaf拓扑，每台服务器接入一台 Leaf。

每组实验在真机环境中预热 10 轮，随后连续计时 100 轮，真机记录各 Rank 的集合通信调用时长，仿真从逐卡时间线中读取对应算子的持续时间。两者均取每轮 32 个 Rank 中的最大耗时作为该轮完成时间，再取 100 轮完成时间的中位数作为该组结果。

记第 $i$ 组实验的实测值与仿真值中位数分别为 $R_i$ 和 $S_i$，则该组相对误差 $e_i$ 与 $n$ 组实验的平均绝对百分比误差（Mean Absolute Percentage Error，MAPE）如@eqt:ch4-ar-mape 所示。

$ e_i = (S_i - R_i) / R_i times 100%, quad "MAPE" = 1/n sum_(i=1)^n abs(e_i). $ <ch4-ar-mape>

*（2）实验结果与分析*

@ch4-ar-p50 列出了五种算法配置在三种不同数据量下的 AllReduce 完成时间中位数及相对误差，全部 15 组实验的 MAPE 为 7.11%。

#captab(
  caption: [32 卡 AllReduce 完成时间中位数及相对误差],
  label: <ch4-ar-p50>,
  columns: (11.2%, 10%, 9.9%, 9.7%, 10.3%, 10.3%, 9%, 10.3%, 10.3%, 9%),
  align: (col, row) => if col > 0 and row > 2 { right + horizon } else { center + horizon },
  cell-inset: (left: 0.1em, right: 0.35em, y: 0.38em),
  middle-rule: 0.5pt,
  hlines: (2,),
)[
  | 请求配置 | 1~KB | < | < | 64~MB | < | < | 256~MB | < | < |
  | ^ | 实测/μs | 仿真/μs | 误差 | 实测/μs | 仿真/μs | 误差 | 实测/μs | 仿真/μs | 误差 |
  | Ring | 1055.945 | 906.150 | −14.19% | 2909.995 | 2808.076 | −3.50% | 9194.605 | 8691.725 | −5.47% |
  | RHD | 1260.565 | 1082.136 | −14.15% | 3081.249 | 2987.132 | −3.05% | 9364.778 | 8873.964 | −5.24% |
  | NHR | 1227.634 | 1212.134 | −1.26% | 3395.711 | 3116.774 | −8.21% | 9489.667 | 8990.932 | −5.26% |
  | NB | 1217.802 | 1178.134 | −3.26% | 3210.194 | 3078.742 | −4.09% | 9397.091 | 8955.117 | −4.70% |
  | Pipeline | 1536.617 | 1162.184 | −24.37% | 2418.944 | 2409.845 | −0.38% | 5824.396 | 6374.989 | +9.45% |
]

按单卡输入量分组统计，1~KB、64~MB 和 256~MB 三组的 MAPE 分别为 11.45%、3.85% 和 6.02%，绝对百分比误差超过 10% 的三组实验均集中在数据量为 1~KB 时，原因是在小数据量场景下，通信库初始化的开销占比较大，算法耗时受数据量影响较小，进而导致了较大的仿真误差。

单卡输入量由 64~MB 增至 256~MB 时，Pipeline 的实测耗时增加了 3.41~ms，仿真耗时增加了 3.97~ms。相比之下，Ring、RHD、NB 和 NHR 的实测耗时增量均超过 6~ms，仿真耗时增量均约为 5.88~ms。Pipeline 的耗时增长较慢的原因主要来源于该算法的机内通信和机间通信重叠的特性。以 AllGather 阶段为例，主流通过 RoCE 在服务器间转发数据分片时，从流可同时通过 HCCS 在服务器内分发已接收的分片，充分利用了机内和机间的链路带宽。

实验结果说明仿真框架在不同算法和不同数据量场景下达到了较高的仿真精度，因此可以基于仿真框架评估大规模昇腾AI集群下的集合通信性能，并根据仿真数据设计和优化集合通信算法。

=== 仿真执行开销测试与复杂度分析

本节以不同卡数规模下的AllReduce算子仿真为例，测试并分析了仿真程序执行的耗时开销和内存占用。

*（1）实验环境与实验方法*

为了验证仿真程序执行时的开销，本节设计实验来评估仿真执行耗时和峰值内存占用。实验主机配备 Intel Core i9-13900HX 处理器和 16~GB 内存，在 Ubuntu~22.04 环境下单线程运行网络仿真程序。

设仿真卡数为 $p$，每台 910B 服务器配备 8 张卡，服务器数 $S=p/8$。每台服务器接入一台 Leaf，所有 Leaf 连接同一台 Spine，所有卡组成一个通信域，每卡输入 1~MB 和 64~MB 的 FP32 数据。

每轮实验仿真一次 AllReduce 算子，采用分层通信的方式，机内使用Mesh算法，机间使用RHD算法。不计入拓扑文件生成和算法建模的耗时，仿真计时包含输入解析、网络初始化、事件处理和结果写出。峰值内存占用取自 Linux 系统返回的资源使用记录。每组串行运行 3 次，实验结果取 3 次测量的中位数。

*（2）实验结果与分析*

@ch4-sim-cost 列出了不同卡数规模下的仿真开销，跨机数据流数不含同步控制消息。单卡输入量为 64~MB 时，卡数从 512 增至 1024，机间通信由 12 轮增至 14 轮，跨机数据流数增大了 2.33 倍，仿真耗时和峰值内存占用分别增大了 3.24 倍和 2.49 倍。

从实验数据中可以看出，在 1024 卡下，单卡输入量从 1~MB 增至 64~MB，仿真耗时由 24.668~s 增至 91.740~s，峰值内存占用约为 8.71~GB。两组负载均产生 14336 条跨机数据流，仿真耗时增加的原因是每条流的分包数量不同，设单卡输入量为 $M$ 字节，机间ReduceScatter通信时第 $i$ 轮每卡发送 $M/(8 dot 2^i)$ 字节，AllGather按相反顺序发送相同大小的分片。按每包最多承载 8096 字节逐流计算，忽略重传和控制报文，两组负载分别需发送 45056 和 2115584 个数据包，由于每个数据包在完成仿真后会释放对应内存，因此峰值内存占用不会随数据包总数增长。

#captab(
  caption: [不同卡数规模和数据量下的 AllReduce 仿真执行开销],
  label: <ch4-sim-cost>,
  columns: (13%, 13%, 18%, 13%, 13%, 15%, 15%),
  align: center + horizon,
  cell-inset: (x: 0.45em, y: 0.38em),
  middle-rule: 0.5pt,
  hlines: (2,),
)[
  | 仿真卡数 | 服务器数 | 跨机数据流数 | 仿真程序耗时/s | < | 峰值内存占用/MB | < |
  | ^ | ^ | ^ | 1~MB | 64~MB | 1~MB | 64~MB |
  | 32 | 4 | 128 | 0.155 | 0.610 | 220.26 | 220.14 |
  | 64 | 8 | 384 | 0.360 | 1.508 | 397.81 | 397.84 |
  | 128 | 16 | 1024 | 0.804 | 3.851 | 770.55 | 770.73 |
  | 256 | 32 | 2560 | 1.971 | 10.671 | 1596.33 | 1596.18 |
  | 512 | 64 | 6144 | 5.873 | 28.314 | 3575.89 | 3576.20 |
  | 1024 | 128 | 14336 | 24.668 | 91.740 | 8920.09 | 8919.77 |
]


*（3）执行复杂度分析*

在上述实验中，设服务器个数为$S$，每台服务器有 28 条机内链路、8 条接入链路和 1 条上联链路，故全网有 $9 S+1$ 个节点和 $37 S$ 条物理链路。在该单 Spine 拓扑中，每次搜索需要扫描目的卡和各交换机的邻接表，全部 $p$ 次搜索的扫描量为 $O(p^2)$。考虑有序数组的查找和插入开销，路由计算阶段的时间复杂度为 $O(p^2 log p)$，空间复杂度为 $Theta(p^2)$。

设网络后端事件累计入队次数为 $K$，同时待处理的事件数峰值为 $Q$。调度器内部使用有序数组维护事件队列，单次插入耗时为 $O(log(1+Q))$，因此仿真调度器处理事件的时间复杂度为 $O(K log(1+Q))$，空间复杂度为 $O(Q)$。

== 本章小结
本章设计并实现了面向昇腾 910B 和 910C 集群的网络流量仿真框架。该框架能根据组网参数生成拓扑并计算路由，然后对 HCCL 算法建模组件生成的逐卡原子操作执行网络仿真调度，最后设计实验测试了仿真结果准确性和仿真执行的开销。

= 面向非均衡分层拓扑的集合通信算法实现和仿真

本章针对各服务器参与卡数不等的场景，本章设计并实现了分层多树 AllReduce 算法，并设计实验使用网络仿真框架评估该算法性能。

== HCCL 算法局限性和研究动机

本节以 AllReduce 为例，分析在昇腾集群下非均衡分层拓扑的集合通信执行时带宽利用不均衡问题，以及HCCL现有算法在非均衡分层拓扑上的不足之处，最后介绍了分层多树算法的设计目标。

=== 非均衡分层拓扑场景下的集合通信
#import "figures/chapter5.typ": unbalanced-topology

如@ch2-fabric 所示，910B 集群的机内和机间通信分别采用 HCCS 直连链路和 RoCE 网络。910C 集群的通信分为机内、超节点内跨机和跨超节点三个层级，前两个层级采用 HCCS 交换网络，跨超节点通信采用 RoCE 网络。若同一通信域内各服务器的参与卡数不完全相同，本文将这些参与卡及其互连链路构成的拓扑称为非均衡分层拓扑。

以混合并行训练中的一个数据并行组为例。该组在 4 台 8 卡 910B 服务器 A、B、C、D 上分别占用 2、2、3、3 张卡，通信域如@ch5-topology 所示。图中 A1、A2 分别对应服务器 A 的 0 号卡和 1 号卡，其余服务器依此类推。设每张参与卡独占一个单向有效带宽为 $b$ 的全双工 RoCE 端口，且交换网络无阻塞，则服务器 $i$ 上的 $k_i$ 张参与卡可用的机间单向聚合带宽为 $k_i b$。

#capfig(
  unbalanced-topology,
  caption: [非均衡分层拓扑的通信域],
  label: <ch5-topology>,
)

如果采用先在机内执行局部规约再执行机间规约的方式，设每张卡的机内局部规约数据均为 120~MB，但每个服务器上的可用的 RoCE 端口数不同，每台服务器在机间规约时均需要发送 $V$ 字节，此时 A、B 服务器的两个端口至少需要 $V/(2 b)$ 的时间才能发完数据。设该阶段的耗时为 $T$，由于四台服务器共发送 $4 V$ 字节，10 个端口的平均发送带宽利用率 $eta$ 如 @eqt:ch5-port-utilization 所示。

$ eta = frac(4 V, 10 b T) <= frac(4 V, 10 b dot V/(2 b)) = 80%. $ <ch5-port-utilization>

即使 A、B 的端口始终满载，C、D 也各有三分之一的发送带宽未得到利用，因此传统的分层通信方式在非均衡分层拓扑下存在带宽无法充分利用的问题，按服务器均分流量容易忽略各机可用端口数的差异，按卡均分流量则可能使多张卡共用的上行链路负载过重，且瓶颈链路上的传输会延长其他参与卡的等待时间，进而影响集合通信算法的整体性能。

=== HCCL 算法在非均衡分层拓扑下的处理方式

在当前HCCL实现中，多机多卡执行集合通信主要采用以下几种方法。

*（1）Ring 算法*

当各服务器参与卡数不等时，HCCL 默认选择单层 Ring，将通信域内的所有 Rank 按编号顺序组成一个环，环上每张卡从前驱接收数据，向后继发送数据，无需与其他服务器上的卡一一对应。

设各机按 A、B、C、D 的顺序连续分配 Rank，机内按卡号递增排列，此时环上有 4 条跨机边，分别为 A2 到 B1、B2 到 C1、C3 到 D1 和 D3 到 A1，其余边均为机内HCCS链路。由于同一台服务器上的卡在环中连续排列，每台服务器只有一张卡通过 RoCE 发送数据，其余卡只使用机内的HCCS链路发送数据，因此会产生链路利用率低的问题。

*（2）Pipeline 算法*

Pipeline 算法按机内编号构造机间环，并将机内 Mesh 与机间 Ring 的并发执行。ReduceScatter 阶段时，主流沿环传输当前轮次的数据块，从流在机内规约上一轮收到的数据块。AllGather 阶段时，主流将上一轮收到的数据块向下一台服务器转发，同时各个从流将上一轮的数据块分发给机内其他卡。要实现这种流水调度要求每个机间的环能覆盖所有服务器，而每张卡只能参与其中一个环，在，C3 和 D3 在 A、B 上均无同号卡，因而无法组成覆盖四台服务器的第三个环。

在@ch5-topology 的通信域中，C3 和 D3 在 A、B 上均无同号卡，因而无法组成覆盖四台服务器的第三个环，如果在非均衡拓扑场景下使用Pipeline算法会导致规约结果缺失部分数据块，因此Pipeline算法只能用于每个服务器卡数完全相等的多机多卡拓扑，不适用于非均衡分层拓扑。

*（3）AHC 算法*

HCCL 的非对称层次化拼接（Asymmetric Hierarchical Concatenate，AHC）算法允许各组参与卡数不同。该算法将各组中持有同一数据区间的卡视为逻辑同号卡，在逻辑同号卡之间执行 AllReduce，再通过组内 AllGather 分发规约结果。

AHC算法将每台服务器上的参与卡划为一组，组间采用 Ring 算法。机内 ReduceScatter 完成后，A、B 的分片边界为 60~MB，C、D 的分片边界为 40~MB 和 80~MB。合并这些边界可将数据划分为@ch5-ahc-slices 所示的四段。对每一段数据，四张逻辑同号卡组成一个机间环，ReduceScatter和AllGather各需 3 轮，每轮每卡发送该段数据量的四分之一。

#captab(
  caption: [四机十卡通信域中 AHC 算法的逻辑同号卡分组与机间发送量],
  label: <ch5-ahc-slices>,
  columns: (23%, 29%, 20%, 28%),
  cell-inset: (x: 0.25em, y: 0.36em),
)[
  | 数据区间（MB） | 逻辑同号卡 | 区间大小（MB） | 每卡发送量（MB） |
  | --- | --- | --- | --- |
  | $[0, 40)$ | A1、B1、C1、D1 | 40 | 60 |
  | $[40, 60)$ | A1、B1、C2、D2 | 20 | 30 |
  | $[60, 80)$ | A2、B2、C2、D2 | 20 | 30 |
  | $[80, 120)$ | A2、B2、C3、D3 | 40 | 60 |
]

以第二段数据区间为例，A1、B1 与 C2、D2 组成机间环，四台服务器上对应的 20~MB 数据在同一环内完成规约。通过这种编排方式，AHC 算法解决了数据块错位问题，使得AHC算法能应用于非均衡分层拓扑，但在组间执行 Ring 算法时，各机承担的发送量相同，此时通信耗时仍受 A、B 服务器的发送带宽限制。

== 分层多树算法的设计和实现

在上例的非均衡分层拓扑下中，Ring 算法在跨机通信时只会使用每台机器上的一个 RoCE 端口，其余端口均空闲，AHC 执行组间 Ring 时的每台机器承担的数据发送量相同，但是在非均衡分层拓扑中每台机器的跨机带宽不完全相同，因此两种算法均存在链路利用率低的问题，而Pipeline算法在非均衡分层拓扑下无法正确执行集合通信语义。

为了解决这个问题，本文设计了分层多树集合通信算法，算法以服务器为树节点，按各机可用带宽选择转发节点，并将不同的数据块分配给不同的树，以均匀分配各机端口的数据发送量，提高跨机链路利用率。

=== 基于服务器带宽的多树构造与数据分配
#import "figures/chapter5.typ": server-trees

传统树算法的执行过程是让每个节点将数据逐层规约到根节点上，然后由根节点将规约后的数据广播逐层转发至所有节点。在@ch5-topology 所示的通信域中，若以服务器 C 为根，将 A、B、D 直接连接到 C，则 C 在规约阶段需接收三份 120~MB 的机内规约结果，在广播阶段需要向三台服务器各发送一份结果。此时，C 的发送量是其他服务器 的 3 倍，而服务器C的可用带宽为其他服务器的 1.5 倍，因此在单树构造下，可能无法满足各个服务器负载均衡。

为使多台服务器分担转发任务，本文根据各服务器的可用带宽确定其能够承担的发送量，再据此构造通信树并确定每棵树负责的数据量。每棵树均覆盖通信域内的全部服务器，各树处理的元素区间互不重叠，所有树需要处理的的数据覆盖完整的输入数据量。

*（1）节点度数与端口负载*

以910B服务器为例，设通信域中有 $n$ 台服务器，$n >= 2$，服务器 $i$ 有 $k_i$ 张参与卡，$1 <= k_i <= 8$。每张参与卡拥有一个单向带宽为 $b$ 的全双工端口，若机间流量可在本机各端口间均分，则服务器 $i$ 的单向可用带宽为 $k_i b$。

设单卡输入量为 $M$ 字节，第 $t$ 棵树负责其中的 $M_t$ 字节。记与服务器 $i$ 直接相连的树边数为该节点的度数 $d_(i t)$。在每条树边上，子节点需要父节点发送部分规约结果，父节点需要向子节点返回全局规约结果。因此，边的两端各发送和接收 $M_t$ 字节，服务器 $i$ 在所有树上的机间发送量 $V_i$ 如@eqt:ch5-tree-volume 所示。

$ V_i = sum_t d_(i t) M_t . $ <ch5-tree-volume>

每台服务器的接收量也为 $V_i$。一棵树有 $n-1$ 条边，各节点度数之和为 $2(n-1)$，由@eqt:ch5-tree-volume 可得该树上总发送量为 $2(n-1) M$ 字节。各机在每棵树上至少连接一条边，都需承担 $M$ 字节的基本发送量。余下的 $(n-2) M$ 字节称为额外发送量，可通过调整各树的节点度数和每棵树上的数据量控制每个服务器承担的额外发送量。

服务器 $i$ 的每个端口平均发送 $V_i slash k_i$ 字节，算法的目标是所有服务器中该值的最大值尽可能小。端口最少的服务器也至少需要发送 $M$ 字节数据，且负载最大的端口至少要承担树上的总发送量平均负载。综合这两个约束，最大端口发送量的下界如@eqt:ch5-port-lower 所示。

$ L_0 = max(frac(M, min_i k_i), frac(2(n-1) M, sum_i k_i)) . $ <ch5-port-lower>

以@ch5-topology 为例，A、B 各有两个端口，分摊 120~MB 的基本发送量时，每个端口至少发送 60~MB 数据量。四台服务器共需发送 720~MB，平均到 10 个端口为 72~MB。此时，$L_0$ 取两者中的较大值 72~MB，相应的机间通信时间下界为 $L_0 slash b$。

#block(sticky: true)[#h(2em)*（2）各服务器额外发送量的分配*]

若将每个端口的发送量限制在 72~MB 以内，A、B 各可发送 144~MB，C、D 各可发送 216~MB。除去每台服务器必须发送的 120~MB，四台服务器承担的额外发送量依次为 24、24、96、96~MB。

因为每个节点在树中度数至少为1，将节点度数超过 1 的部分称为额外度数。每棵树共需分配 $=n-2$ 个额外度数。在极端情况下，将一棵树按照线性链表结构相连，各节点度数至多为 2，最大端口发送量为 $2M$ 字节。以910B服务器为例，每台服务器最大规模为8卡，至多有 8 个端口，因此在这一负载范围内，单台服务器最多发送 $16M$ 字节，去除基本发送量后至多为 $15M$ 字节。据此，算法可以将单棵树上每个节点的额外度数上界为 $H=min(n-2,15)$ 以内。

设每端口平均发送量的上限为 $L$，初值取 $L_0$。服务器 $i$ 可承担的额外发送量受端口带宽和节点度数共同限制，取 $k_i L-M$ 与 $H M$ 中的较小值，算法将其换算成元素个数并向下取整。

算法首先尝试用一棵树处理全部输入，此时节点每增加一个度数就要多发送 $M$ 字节。将各机额外发送量的上限分别除以 $M$ 并向下取整，若结果之和不少于 $n-2$，则优先向可增加度数较多的服务器分配额外度数。在示例中，各机的额外发送量上限均小于 120~MB，因而需要划分数据并构造多棵树。

#block(sticky: true)[#h(2em)*（3）树间数据划分与逐层建树*]

由于规约结果需要从叶子节点到根节点逐层转发，随着树的高度增大，数据传输的轮次也会随之增大。若单树无法满足负载要求，或树高超过 $floor(log_2 n)+1$ ，算法转入多树构造。若各机可承担的额外发送量之和超过实际需要，则按各机可用额外发送量最大值所占比例分配，为避免分别基于元素个数取整导致的分配总量不足，算法将前 $i$ 台服务器总计额外发送元素数向下取整，再减去前 $i-1$ 台的分配量，得到第 $i$ 台的分配量。

设当前还有 $R$ 个元素待分配，服务器 $i$ 尚需额外发送 $e_i$ 个元素。若当前树处理 $s$ 个元素，服务器 $i$ 的额外度数为 $x_i$，则该机需额外发送 $s x_i$ 个元素。分配后应满足 #box[$0 <= e_i - s x_i <= H(R-s)$]。左侧约束保证本次分配不超过该机尚需承担的发送量，右侧约束保证余下的 $R-s$ 个元素足以分担剩余任务。由此可确定各机额外度数的整数取值范围，分配过程如@ch5-tree-split 所示。

#block(breakable: false)[
  #algorithm(
    title: [按各服务器的额外发送量划分数据并构造通信树],
    horizontal-offset: 3.4em,
    line-numbers-format: n => if n == 1 { [*输入*] } else if n == 2 { [*输出*] } else { [#(n - 2):] },
    {
      Line[服务器数 $n$，待分配元素数 $R$，各机额外发送元素数 $e_i$，额外度数上限 $H$]
      Line[各棵树的父子节点表及所负责的元素数]
      While([$R > 0$], {
        Line[取 $s <- max(1, floor(R/3))$，确定各机额外度数的取值范围]
        While([无法在各机取值范围内合计分配 $n-2$ 个额外度数], {
          Line[将 $s$ 减半并向下取整，重新计算各机的取值范围]
        })
        Line[各机先取额外度数的下限，再按上限降序依次增加，直至总和为 $n-2$]
        Line[固定各机的额外度数 $x_i$，将 $s$ 增大至仍满足上述约束的最大整数]
        Line[以 $1+x_i$ 为节点度数逐层建树，记录父子关系和片长 $s$]
        Line[对各服务器更新 $e_i <- e_i - s x_i$，令 $R <- R-s$]
      })
    },
  ) <ch5-tree-split>
]

初始先尝试确定一组可行的节点度数，度数确定后，算法再扩大当前分片，使能沿同一棵树传输的相邻元素尽量合并，减少重复建树和消息启动的开销。

建树时，算法按节点度数降序排列服务器，度数相同时按树编号轮换排序起点，选取排在首位的服务器作为根节点，再按顺序逐层接入尚未入树的服务器，度数为 $d$ 的根节点可连接 $d$ 个子节点，非根节点已有一条边连向父节点，只能再连接 $d-1$ 个子节点，然后将度数为 1 的非根节点设置为叶子节点。

#block(sticky: true)[#h(2em)*（4）四机十卡通信域的建树结果与端口负载*]

在本节例子中，每张卡输入 120~MB 的 FP32 数据，A、B 各需额外发送 24~MB，C、D 各需额外发送 96~MB。四台服务器构成一棵树时，共需分配 $2$ 个额外度数。第一棵树以 C 为根，A、B、D 为叶子节点，两个额外度数均由 C 承担。由@eqt:ch5-tree-volume 可知，C 在该树上共发送 $3 M$ 字节，其中额外发送量为 $2 M$ 字节。因此，第一棵树的分片大小为 $48$~MB。同理，以 D 为根的第二棵树也可分配 48~MB。

前两棵树各处理 48~MB 后，剩余数据量为 24~MB，A、B 仍各需额外发送 24~MB。若按@ch5-tree-split 取剩余数据量的三分之一作为初始片长，则 A、B 的额外度数上限均为 2，依次分配后将得到两棵各处理 12~MB 的星形树。

为减少树的数量，也可让 A、B 在同一棵树上分担转发任务。将剩余的 $R$ 个元素全部分配给第三棵树时，$s=R$，额外发送量的为 $e_i=R x_i$。由于 #box[$e_A=e_B=R$] 且 #box[$e_C=e_D=0$]，只需给 A、B 各分配一个额外度数，即可在保持各机发送量不变的情况下，用一棵树处理剩余的 24~MB 数据。

三棵树的结构如@ch5-server-trees 所示，箭头表示规约方向，广播方向与之相反。以 MB 为单位，三个分片在输入张量中的偏移区间依次为 $[0, 48)$、$[48, 96)$ 和 $[96, 120)$。

#capfig(
  server-trees,
  caption: [各树的结构与数据量大小],
  label: <ch5-server-trees>,
)

在第三棵树上，B 将本机与 D 的局部规约结果合并后发送给根节点 A，再将 A 返回的全局规约结果转发给 D。B 在规约和广播阶段各发送 24~MB，合计发送 48~MB。各机的机间发送量如@ch5-tree-load 所示。

#captab(
  caption: [四机十卡通信域中分层多树的机间发送量（MB）],
  label: <ch5-tree-load>,
  columns: (15%, 13%, 13%, 13%, 19%, 27%),
  cell-inset: (x: 0.2em, y: 0.36em),
)[
  | 服务器 | 树 1 | 树 2 | 树 3 | 合计发送量 | 多树每端口 |
  | --- | --- | --- | --- | --- | --- |
  | A | 48 | 48 | 48 | 144 | 72 |
  | B | 48 | 48 | 48 | 144 | 72 |
  | C | 144 | 48 | 24 | 216 | 72 |
  | D | 48 | 144 | 24 | 216 | 72 |
]

以第一棵树中 A 向 C 发送的 48~MB 数据为例，A 上的两张卡各需发送 24~MB，C 上的三张卡各需接收 16~MB。由于两端的分片边界不同，还需根据各卡负责的数据区间确定收发双方及其传输量。

=== 服务器卡数不等时的跨机分片映射
#import "figures/chapter5.typ": edge-slices

当服务器 A 中的卡 A1 需要给服务器C发送24MB数据时，由于两个服务器的卡数不同，A1需要给C1发前16MB的数据，给C2发后8MB的数据。为使相同位置的元素在同一张卡上完成规约，分层多树算法先按张量偏移确定各卡在本机负责的元素区间，再对每条树边两端的区间求交，确定收发双方及其传输量。

#block(sticky: true)[#h(2em)*（1）机内分片的划分与归属*]

设每个元素占 $w$ 字节，第 $t$ 棵树负责 $N_t=M_t slash w$ 个元素，在初始数据中的起始元素偏移为 $o_t$。各服务器均以 $o_t$ 为起点，按本机参与卡数划分这 $N_t$ 个元素。各机参与卡按通信域中的排列顺序从 1 开始编号。记服务器 $i$ 上前 $r$ 张卡累计负责的元素数为 $p_(i,r)$，则第 $r$ 张卡负责的片内元素区间 $I_(i,r)$ 如@eqt:ch5-card-interval 所示。

$ p_(i,r) = floor(frac(r N_t, k_i)), quad I_(i,r) = [p_(i,r-1), p_(i,r)), quad 1 <= r <= k_i . $ <ch5-card-interval>

其中，$p_(i,0)=0$，$p_(i,k_i)=N_t$。片内元素区间计算时对累计元素数向下取整，区间元素数取相邻边界之差，使各卡负责的元素数最多相差 1。例如，将 11 个元素分给 3 张卡时，分片边界依次为 0、3、7、11，三张卡分别负责 3、4、4 个元素。

机内 ReduceScatter 时，第 $r$ 张卡对本机各卡输入张量中 $[o_t+p_(i,r-1), o_t+p_(i,r))$ 区间内的数据逐元素规约，得到局部规约结果。在同一棵树上，服务器 $i$ 的分片边界只取决于 $N_t$ 和 $k_i$，因此无论相邻服务器有多少张参与卡，本机负责某一元素的卡均保持不变。

#block(sticky: true)[#h(2em)*（2）基于区间交集的跨机收发矩阵*]

设服务器 $i$ 是服务器 $j$ 的子节点。规约阶段，发送端的第 $r$ 张卡持有区间 $I_(i,r)$ 的部分规约结果，接收端的第 $s$ 张卡负责区间 $I_(j,s)$。两张卡之间只需传输这两个区间的交集。以发送卡为行、接收卡为列构造 $k_i times k_j$ 的收发矩阵 $Q$，矩阵元素 $q_(r,s)$ 为两张卡的交集的长度，计算方法如@eqt:ch5-edge-count 所示。

$ q_(r,s) = max(0, min(p_(i,r), p_(j,s)) - max(p_(i,r-1), p_(j,s-1))) . $ <ch5-edge-count>

算法逐行遍历矩阵，跳过值为 0 的项，对于每个非零项，按行、列下标从两台服务器的参与卡列表中取得源 Rank 和目的 Rank，分别执行 TxWithReduce 和 RxAsync 操作，两条原子操作的的消息大小均为 $w q_(r,s)$ 字节。广播时，收发双方互换，区间交集不变，收发矩阵为 $Q^upright(T)$，发送操作改为 TxAsync。

接收端各卡负责的区间互不重叠且覆盖 $[0,N_t)$，故第 $r$ 行的非空交集恰好构成 $I_(i,r)$ 的一个划分。同理，第 $s$ 列的非空交集恰好覆盖 $I_(j,s)$。因此，矩阵的行和与列和满足

$ sum_(s=1)^(k_j) q_(r,s) = p_(i,r) - p_(i,r-1), quad sum_(r=1)^(k_i) q_(r,s) = p_(j,s) - p_(j,s-1) . $ <ch5-edge-sums>

由@eqt:ch5-edge-sums 可知，在一条树边的每个传输方向上，每个元素恰好传输一次，总传输量仍为 $M_t$ 字节。计算收发矩阵需检查 $k_i k_j$ 对卡，两端分别有 $k_i-1$ 和 $k_j-1$ 个数据切分点，合并后至多形成 #box[$k_i+k_j-1$ 个非空区间]，每个区间对应一次数据发送操作。

#block(sticky: true)[#h(2em)*（3）四机十卡通信域的跨机分片映射*]

如@ch5-edge-slices 所示，第一棵树上 A 的分片边界为 24~MB，C 的分片边界为 16~MB 和 32~MB。合并两端的边界后，A1 将前 16~MB 发给 C1，后 8~MB 发给 C2。A2 将前 8~MB 发给 C2，后 16~MB 发给 C3。

#capfig(
  edge-slices,
  caption: [第一棵树上服务器 A 向服务器 C 发送数据的分片映射],
  label: <ch5-edge-slices>,
)

将收发矩阵的行按 A1、A2 排列，列按 C1、C2、C3 排列。将矩阵中各项的传输量换算为 MB，可以计算得到收发矩阵Q的值，如 @eqt:ch5-edge-example 所示。

$ Q = mat(16, 8, 0; 0, 8, 16) . $ <ch5-edge-example>

式中每行之和均为 24~MB，每列之和均为 16~MB，表示服务器A的每张卡共需要发送24MB数据，服务器B的每张卡共需要发送16MB数据。以第二行第二列为例，A2 负责 $[24,48)$，C2 负责 $[16,32)$，两者的交集为 $[24,32)$，传输量为 #box[$min(48,32)-max(24,16)=8$~MB]。这段数据在 A2 所持分片中的起始偏移为 0，在 C2 所持分片中的起始偏移为 8~MB。因此，C2 将来自 A1 的 $[16,24)$ 与本卡分片的前半部分规约，将来自 A2 的 $[24,32)$ 与后半部分规约。

同一棵树上的 D 与 C 均有 3 张参与卡，分片边界完全一致。D2 可将整个 16~MB 分片一次发给 C2。因此，C2 从 A 接收两条消息，从 D 只接收一条消息，两者传输的数据量相等。

广播时，C2 将规约结果的前后两半分别发回 A1 和 A2，然后用同样的方式向 B1 和 B2 发送数据，向 D2 则一次发送完整分片。因此，C2 在第一棵树上共发送 $48$~MB。在第二棵树和第三棵树上，C 均为叶子节点。C2 在第二棵树上向 D2 发送 16~MB，在第三棵树上向 A1 和 A2 各发送 4~MB。三棵树上 C2 的机间发送量合计为 72~MB，占服务器 C 总发送量的三分之一。

=== 机内规约与机间多树通信的执行过程
#import "figures/chapter5.typ": tree-reduce-sequence

在@ch5-server-trees 所示的前两棵树上，服务器 B 均为叶子节点，需要将两棵树的机内规约结果分别发给根节点 C 和 D。在第三棵树上，B 是 D 父节点，也是 A 的子节点，此时 B 上的每张卡都需先将 D 发来的数据与本机对应位置的数据规约，然后向 A 发送部分规约结果。

算法执行时，需要先根据各棵树的连接关系和收发矩阵，为每个 Rank 数据收发操作。该算法整体可以分为三个阶段，分别对应机内ReduceScatter、机间多树规约、反向广播与机内AllGather三个阶段，各卡之间通过TxAck、TxWaitDone等同步操作处理数据收发先后关系。

#block(sticky: true)[#h(2em)*（1）机内ReduceScatter*]

服务器 $i$ 上的第 $r$ 张卡根据@eqt:ch5-card-interval 确定本卡在各棵树上负责的元素区间，按树编号依次执行 MemCopy，将各个区间内的本卡输入复制到规约缓冲区。完成全部拷贝后，该卡向机内其余各卡发出 TxAck，再通过 RxAck 等待各卡的输入就绪通知，表示本卡的CCL缓冲区数据已经准备就绪。

同步完成后，每张卡按树编号依次处理各自的分片。对于每个分片，该卡需要执行 $k_i-1$ 次 HcclReduceAsync，经 HCCS 依次读取其余各卡对应区间的数据，与CCL缓冲区中的数据执行规约计算，若该服务器仅有一张卡参与通信，则直接将该卡的初始数据作为规约后的数据。

以本节例子中的服务器 B 为例，B1 和 B2 分别负责每棵树所分数据的前半段和后半段，以下区间偏移量以 MB 为单位。B1 负责的三个区间依次为 $[0,24)$、$[48,72)$ 和 $[96,108)$。B1 先复制本卡的这三段数据，与 B2 交换就绪通知后，再从 B2 的相同位置依次读取 24~MB、24~MB 和 12~MB 的数据进行规约。最终两张卡各持有 60~MB 的机内规约结果。

#block(sticky: true)[#h(2em)*（2）机间多树规约*]

每张卡完成机内ReduceScatter后，需要在每棵树上依次执行机间规约。记第 $t$ 棵树负责的一个元素在所有输入数据中的下标为 $u$，服务器 $i$ 上第 $r$ 张卡的输入为 $x_(i,r)[u]$。设服务器 $i$ 的子节点集合为 $cal(C)_(i,t)$，以该机为根的子树在此位置的部分和为 $z_(i,t)[u]$，可以得到$z_(i,t)[u]$的计算公式如@eqt:ch5-subtree-sum 所示。

$ z_(i,t)[u] = sum_(r=1)^(k_i) x_(i,r)[u] + sum_(j in cal(C)_(i,t)) z_(j,t)[u] . $ <ch5-subtree-sum>

式中， $sum_(r=1)^(k_i) x_(i,r)[u]$已在机内ReduceScatter时求得。对叶子节点，$sum_(j in cal(C)_(i,t)) z_(j,t)[u]$为零，可直接将本机的部分和发给父节点。中间节点上的每张卡从各子节点逐段接收数据并规约，需要接收的对应分片由收发矩阵Q给出。待整个分片规约完成后，该卡再按收发矩阵Q将局部规约结果发给父节点，根节点上的各卡完成规约后，根节点的每张卡各自拿到一部分全局规约结果。

在本节例子的第三棵树上， D1 和 D2 分别负责 $[96,104)$ 和 $[104,112)$，B1 负责 $[96,108)$。因此，D1 将本卡的 8~MB 数据全部发给 B1，D2 只将前 4~MB 发给 B1，后 4~MB 则发给 B2。@ch5-tree-reduce-sequence 给出了 B1 接收并规约这两段数据后向 A1 发送部分和的过程。其中横向的箭头表示数据或同步传输的方向，纵向箭头表示流上的执行顺序。

以 D1 向 B1 发送数据为例，接收端 B1 先执行 TxAck，通知 D1 接收缓冲区已就绪。D1 通过 RxAck 收到通知后，执行 TxWithReduce，B1 执行与之配对的 RxAsync。当数据发送和规约完成后，D1 和 B1 分别执行 TxWaitDone 和 RxWaitDone，确认本次发送和接收完成。

#capfig(
  tree-reduce-sequence,
  caption: [ B1 接收并规约数据后向 A1 发送部分和的操作时序],
  label: <ch5-tree-reduce-sequence>,
)

B1 接收完 D1 的数据并规约后，$[96,104)$ 内的数据已包含 B、D 两台服务器上共五张卡的贡献，此时B1还没有接收D2的数据，$[104,108)$ 内此时只有 B1 和 B2 的部分和，必须等待所有子节点的数据处理完成之后，B1才能向A1发送数据，在算法编排中B1需要执行完所有子节点的操作之后才能执行RxAck，确认可以开始向 A1 发送数据。

#block(sticky: true)[#h(2em)*（3）反向广播与机内AllGather*]

每张卡完成所有树的机间规约后，需要在每棵树上依次执行反向广播和机内 AllGather。根节点上的各卡将全局规约结果发给子节点，非根节点先从父节点接收全局规约结果，若该节点有子节点，则继续向下转发。广播时沿原树从根向叶子节点，无需执行规约操作，发送端将 TxWithReduce 改为 TxAsync，接收端仍执行 RxAsync。

在本节例子中，B1 向 A1 发送部分和后，先完成前两棵树的广播接收和机内AllGather，再从 A1 接收第三棵树的 12~MB 规约结果。B1 将前 8~MB 发给 D1，后 4~MB 发给 D2，D2 还需从 B2 接收剩余的 4~MB，才能补齐本卡负责的 $[104,112)$ 区间。

由于各棵树的广播结果先后到达，算法在每棵树的机内AllGather前分别进行同步。每张卡完成当前树的机间收发后，先向机内其余各卡发出 TxAck，再逐一通过 RxAck 等待对端就绪，并执行 MemCopy 读取对端负责的分片，拷贝长度由对端的持有分片长度决定，写入位置由该分片在原数据中的起始偏移决定。

将分层多树算法在第三章的算法建模工具中实现之后，可以生成如@ch5-b1-operations 所示的原子操作系列，表中按执行顺序列出了 B1 在三棵树上的需要执行的原子操作，其中stage值的0、1、2分别对应机内ReduceScatter、机间多树规约、反向广播与机内AllGather三个阶段，phase值表示该操作对应树的编号，phase值为-1的操作为机内同步操作，不涉及任何树的数据。

#captab(
  caption: [B1 的原子操作序列],
  label: <ch5-b1-operations>,
  columns: (8%, 7%, 7%, 22.5%, 41%, 14.5%),
  align: (col, row) => if col in (3, 4) and row > 1 { left } else { center },
  cell-inset: (x: 0.12em, y: 0.4em),
)[
  | 序号 | stage | phase | 操作内容 | 原子操作序列 | 分片大小/MB |
  | --- | --- | --- | --- | --- | --- |
  | 0–2 | 0 | 1–3 | 拷贝本卡分片 | MemCopy $times 3$ | 24、24、12 |
  | 3–4 | 0 | $-1$ | 与 B2 交换就绪通知 | TxAck → RxAck | — |
  | 5–7 | 0 | 1–3 | 从 B2 读取并规约 | HcclReduceAsync $times 3$ | 24、24、12 |
  | 8–10 | 1 | 1 | 向 C1 发送部分和 | RxAck → TxWithReduce → TxWaitDone | 16 |
  | 11–13 | 1 | 1 | 向 C2 发送部分和 | RxAck → TxWithReduce → TxWaitDone | 8 |
  | 14–16 | 1 | 2 | 向 D1 发送部分和 | RxAck → TxWithReduce → TxWaitDone | 16 |
  | 17–19 | 1 | 2 | 向 D2 发送部分和 | RxAck → TxWithReduce → TxWaitDone | 8 |
  | 20–22 | 1 | 3 | 从 D1 接收并规约 | TxAck → RxAsync → RxWaitDone | 8 |
  | 23–25 | 1 | 3 | 从 D2 接收并规约 | TxAck → RxAsync → RxWaitDone | 4 |
  | 26–28 | 1 | 3 | 向 A1 发送部分和 | RxAck → TxWithReduce → TxWaitDone | 12 |
  | 29–31 | 2 | 1 | 从 C1 接收规约结果 | TxAck → RxAsync → RxWaitDone | 16 |
  | 32–34 | 2 | 1 | 从 C2 接收规约结果 | TxAck → RxAsync → RxWaitDone | 8 |
  | 35–37 | 2 | 1 | 同步后拷贝 B2 分片 | TxAck → RxAck → MemCopy | 24 |
  | 38–40 | 2 | 2 | 从 D1 接收规约结果 | TxAck → RxAsync → RxWaitDone | 16 |
  | 41–43 | 2 | 2 | 从 D2 接收规约结果 | TxAck → RxAsync → RxWaitDone | 8 |
  | 44–46 | 2 | 2 | 同步后拷贝 B2 分片 | TxAck → RxAck → MemCopy | 24 |
  | 47–49 | 2 | 3 | 从 A1 接收规约结果 | TxAck → RxAsync → RxWaitDone | 12 |
  | 50–52 | 2 | 3 | 向 D1 转发规约结果 | RxAck → TxAsync → TxWaitDone | 8 |
  | 53–55 | 2 | 3 | 向 D2 转发规约结果 | RxAck → TxAsync → TxWaitDone | 4 |
  | 56–58 | 2 | 3 | 同步后拷贝 B2 分片 | TxAck → RxAck → MemCopy | 12 |
]

在前两棵树上，B1 各向根节点发送 24~MB。在第三棵树上，B1 向 A1 发送 12~MB，还需要向 D1 和 D2 合计转发 12~MB。因此，B1在三棵树上的总数据发送量为 72~MB。

对任一元素，每个子节点都恰好向父节点传递一次该元素的部分和，叶子节点的部分和仅包含本机各卡的输入。各个节点的数据按@eqt:ch5-subtree-sum 逐层规约至根节点时，每张卡的输入数据恰好参与一次求和，将该树的规约结果存储在根节点。反向广播和机内AllGather负责将规约结果逐层转发给树上的所有节点，各树负责的区间互不重叠且能覆盖整个全量数据，因此最终所有卡均能获得相同的完整规约结果。

== 仿真实验与性能分析
本文基于分层多树算法的设计思路，已经在HCCL源码和算法建模工具中实现了该算法，HCCL可以在算法分析器中调用分层多树算法，在无卡环境下验证算法语义正确性，在算法建模工具中，可以生成该算法的原子操作序列然后在网络仿真框架中验证大规模昇腾AI集群下的算法性能。
=== 算法语义正确性验证

以AllReduce算子为例，在HCCL实现分层多树算法后，可以通过在算法分析器中执行不同数据量和卡数规模的分层多树算法，验证该算法的规约语义正确性和各卡输出数据完整性。

本文通过 LLT 用例调用 HCCL 算法分析器，指定分层多树算法，对 FP32 数据执行求和规约，在无卡环境下模拟各 Rank 的数据搬运和规约过程。实验选取 6 种通信域,构造如@ch5-semantic-check 所示的非均衡分层拓扑，数据量选取1~KB、64~MB 和 256~MB三种情况，对应的 FP32 元素数分别为 $2^8$、$2^24$ 和 $2^26$，共构成 18 组用例。

#captab(
  caption: [分层多树 AllReduce 的建树个数与语义校验结果],
  label: <ch5-semantic-check>,
  columns: (12%, 28%, 12%, 12%, 12%, 24%),
  cell-inset: (x: 0.12em, y: 0.36em),
  middle-rule: 0.5pt,
  hlines: (2,),
)[
  | 通信域配置 | < | 算法建树个数（棵） | < | < | 样例通过数/总数 |
  | 总卡数 | 各机参与卡数 | 1~KB | 64~MB | 256~MB | ^ |
  | 8 | $(2, 2, 2, 2)$ | 2 | 2 | 2 | 3/3 |
  | 10 | $(2, 2, 3, 3)$ | 4 | 4 | 7 | 3/3 |
  | 11 | $(1, 1, 1, 8)$ | 1 | 1 | 1 | 3/3 |
  | 36 | $(1, 2, 3, 4, 5, 6, 7, 8)$ | 1 | 1 | 1 | 3/3 |
  | 64 | $1-8$不等 | 10 | 10 | 10 | 3/3 |
  | 1024 | $1-8$不等 | 15 | 16 | 16 | 3/3 |
]

@ch5-semantic-check 统计了算法建模工具为单次 AllReduce 操作构造的机间通信树数量。8 卡用例中，两棵树各处理一半数据。11 卡和 36 卡用例中，单台服务器即可承担全部额外发送量，因而只需一棵星形树。在64卡和1024卡的用例上，非均衡分层拓扑规模增大，算法需要通过增大树的个数来均衡分配各个服务器的端口负载。上述 18 组用例均通过算法分析器语义校验，结果说明分层多树算法在不同通信域和数据量规模下均能满足 AllReduce 的算子语义。

=== 算法复杂度分析

设通信域内有 $n$ 台服务器、$p$ 张参与卡，单卡输入 $N$ 个元素，共 $M$ 字节。在建树过程中，每次选取片长需遍历 $n$ 台服务器，若片长不可行则将其减半继续搜索。由于初始片长小于 $N$，每棵树至多试探 #box[$1+floor(log_2 N)$ 次]，因此选取可行片长的时间复杂度为 $O(n log N)$。分配额外度数和逐层建树时，算法分别按额外度数上限和节点度数对服务器排序，两次排序各需 $O(n log n)$ 时间。连接 $n-1$ 条树边和更新各机剩余发送量共需 $O(n)$ 时间。将上述开销累加，可得构造 $m$ 棵树的时间复杂度为 #box[$O(m n (log N + log n))$]，存储各树的父子关系和片长需要 $Theta(m n)$ 空间。

在算法执行阶段，由于每台服务器卡数存在上限，每张卡处理一棵树的分片只需常数次机内拷贝、规约和同步操作，故机内原子操作总数为 $O(m)$。每棵树有 #box[$n-1$ 条边]，树边 $(i,j)$ 对应的收发矩阵中，两个服务器之间的数据收发操作个数与服务器卡数有关，每台服务器的卡数 p 为常数值，因此机间原子操作总数为 $O(m n)$。

=== 算法性能实验测试
#import "figures/chapter5.typ": tree-input-times

本节实验测试了多机多卡非均衡分层拓扑场景下的 Ring 算法、 AHC 算法和分层多树算法，在仿真框架中测试了大规模集群场景下不同算法的仿真结果。

#block(sticky: true)[#h(2em)*（1）实验环境*]

实验主机配备 Intel Core i9-13900HX 处理器，在Ubuntu 22.04 环境下第四章设计的网络流量仿真框架。算法建模组件使用 Python 3.10.12 执行，仿真后端使用 GCC 11.4.0 编译，每个仿真进程以单线程运行。

仿真拓扑以 910B 服务器为例，每台服务器最多有 8 张卡参与通信，机内各卡通过 HCCS 全互连。每台服务器接入一台独立的 Leaf 交换机，各 Leaf 的上行链路连接至同一台 Spine 交换机。机内和机间同步信号时延为 2~μs，每段 RoCE 链路的传播时延为 0.5~μs，发送启动时延为 3~μs，单包最大有效载荷为 8096~B。

#block(sticky: true)[#h(2em)*（2）实验设计与评价指标*]

按服务器编号和本地卡号为 $p$ 张卡连续分配 Rank，各卡组成一个通信域，每次仿真执行一次阻塞式 AllReduce，对 FP32 数据进行求和规约。

Ring 算法为HCCL该场景下默认选择的算法，该算法按全局 Rank 编号组环，不考虑机内和机间链路的影响。AHC 将持有相同数据区间的卡组成逻辑同号卡组，在各组内执行机间 Ring。分层多树按照树的结构从底部向上逐层执行机间规约，随后依次完成各棵树的反向广播和对应的机内 AllGather。

每台服务器上的卡数均为1-8不等，各 Rank 同时开始执行仿真，取各卡耗时的最大值作为算子的完成时间。仿真计时不计入算法建模、路由计算和工作负载读取的开销，同步消息发送开销在网络仿真中看作一次4字节的数据包传输。

#block(sticky: true)[#h(2em)*（3）通信域规模对完成时间的影响*]

通信数据量固定为 15~MB，通信域规模 $p$ 从 32 卡逐次加倍至 1024 卡，服务器数 $n=p/4$。实验统计了Ring算法、AHC算法和分层多树算法在算法建模后的的原子操作个数和仿真得到的算子完成时间，以及在不同拓扑下的分层多树算法建树个数。

#captab(
  caption: [数据量为 15~MB 时不同通信域规模下的原子操作数与算子完成时间],
  label: <ch5-tree-scale>,
  columns: (9%, 11%, 8%, 11%, 11%, 13%, 11%, 12%, 14%),
  cell-inset: (x: 0.15em, y: 0.36em),
  middle-rule: 0.5pt,
  hlines: (2,),
)[
  | 总卡数 | 服务器数 | 树数 | 原子操作数/条 | < | < | 完成时间/ms | < | < |
  | ^ | ^ | ^ | Ring | AHC | 分层多树 | Ring | AHC | 分层多树 |
  | 32 | 8 | 7 | 12064 | 16537 | 1676 | 2.412 | 3.084 | 4.948 |
  | 64 | 16 | 10 | 48704 | 69610 | 3424 | 3.355 | 3.805 | 7.979 |
  | 128 | 32 | 11 | 195712 | 274388 | 6932 | 5.211 | 5.345 | 9.771 |
  | 256 | 64 | 13 | 784640 | 1089448 | 13972 | 9.022 | 8.551 | 12.764 |
  | 512 | 128 | 14 | 3142144 | 4341584 | 27944 | 17.737 | 15.209 | 15.205 |
  | 1024 | 256 | 16 | 12575744 | 17333920 | 55972 | 35.494 | 28.364 | 17.912 |
]

由@ch5-tree-scale 可知，在所测通信域规模范围内，Ring 和 AHC 算法的原子操作总数均与参与卡数 $p$ 的平方近似成正比。Ring 算法在 $p$ 张卡组成的环上执行 $2(p-1)$ 轮通信，AHC 算法按数据区间分别组环，在每个由 $n$ 张逻辑同号卡组成的机间环上执行 $2(n-1)$ 轮通信。由于 $n=p/4$，两种算法中各环的参与卡数和通信轮数均随 $p$ 线性增长。而分层多树算法的原子操作数主要取决于树的个数和每个树的高度，随通信卡数增大而增大的幅度较小，因此在六组实验中分层多树算法的原子操作数均小于Ring算法和AHC算法。

#capfig(
  image("figures/ch5-tree-scale.svg", width: 100%),
  caption: [单卡输入 15~MiB 时不同通信域规模下的 AllReduce 完成时间],
  label: <ch5-tree-scale-times>,
)

三种算法的完成时间随通信域规模的变化如@ch5-tree-scale-times 所示。32、64 和 128 卡时，Ring 的完成时间最短，256 卡时AHC算法完成时间最短，512 卡时，分层多树的完成时间比 Ring 少 14.27%，与 AHC 算法持平。从 512 卡扩展至 1024 卡时，Ring 算法和 AHC 算法的完成时间分别为35.494~ms和28.364~ms，分层多树算法的完成时间为17.912~ms,算子完成时间比Ring算法和AHC算法少 49.54% 和 36.85%，此时分层多树算法表现出性能优势，结果说明在大规模非均衡分层拓扑下，分层多树算法比Ring算法和AHC算法更好。

== 本章小结
本章针对大规模昇腾AI集群中非均衡分层拓扑下机间带宽利用率低的问题，设计并实现了分层多树算法，该算法根据各服务器的可用带宽构造通信树并为每棵树分配数据，依据各卡分片区间的交集确定跨机收发矩阵。在 HCCL 算法分析器中执行了 18 组测试用例，所有用例均通过了语义校验。使用仿真框架验证了算法的性能开销，结果表明，该算法在大规模集群下的执行耗时低于 Ring 算法和 AHC 算法。

= 总结与展望

== 全文总结

在大模型分布式训练中，各计算卡通过集合通信完成梯度规约和参数分发。即使参与卡数和单卡输入量相同，不同的分片和转发方式也会改变各卡的收发次序及链路负载。多条通信流竞争同一条链路时，分片传输过程中的排队等待还会推迟后续规约和转发操作的执行。为分析算法编排与网络传输对集合通信性能的影响，本文面向大规模昇腾集群，主要开展了以下三个方面的研究工作。

（1）设计并实现了基于原子操作分解的 HCCL 集合通信算法建模组件，该组件根据算法的分片与调度规则，将一次集合通信分解为各卡上的数据传输、内存拷贝、规约计算和同步信号等原子操作，结合流内执行时序、流间同步及跨卡收发依赖，预估无链路竞争时的算子完成时间。针对 7 类集合通信算子共 37 种算法，本文进行了 39 组对照实验，各组建模结果中的操作类型、收发对象、数据量、执行顺序及同步依赖均与 HCCL 算法分析器的日志记录一致。

（2）基于 SimAI 和 NS-3 设计并实现了昇腾集群网络流量仿真框架。该框架根据 910B 服务器和 910C 超节点的互连结构生成拓扑并计算路由，对于HCCS链路采用时延带宽模型计算链路上的传输耗时，对于RoCE链路需要对网络中的排队、转发及拥塞控制过程进行逐包仿真。调度器读取并调度HCCL集合通信算法建模组件中生成的逐卡原子操作，然后在各个操作的完成时刻推进后续操作，进而得到集合通信算子的执行耗时。在 32 卡昇腾 910B4 集群上，本文选取 5 种 AllReduce 算法和 3 种数据量大小进行对照实验。以各组算子完成时间的中位数为比较指标，15 组仿真结果相对实测值的平均绝对百分比误差为 7.11%。

（3）针对面向大规模昇腾集群场景下的非均衡分层拓扑，设计并实现了分层多树集合通信算法算法。本文以服务器为树节点，依据各机可用带宽分配额外发送量，进而确定节点在各树中的度数和每棵树所处理的数据量，每个服务器在通过所在树确定跨机收发对象和传输量，然后将子节点的部分规约结果发给父节点上负责相应区间的卡进行规约。在算法正确性验证的实验中，选取了 6 种通信域和 3 种单卡输入量，在 HCCL 算法分析器中验证了分层多树算法的正确性，18组用例均通过测试。在 910B 集群的仿真实验中，测试了不同卡数规模下Ring算法、AHC算法和分层多树算法的算子完成时间，规模为 1024 卡时，分层多树的完成时间为 17.912~ms，算子完成时间比 Ring 算法和 AHC 算法分别降低 49.54% 和 36.85%。

综上所述，本文以逐卡原子操作序列为基础，将 HCCL 算法建模与网络流量仿真相结合，分析了数据分片、同步等待及链路竞争对算子完成时间的影响，然后基于非均衡分层拓扑设计并实现了分层多树算法，为昇腾集群上集合通信算法的性能分析与优化奠定了基础。

== 不足与展望

本文在集合通信建模精度、网络仿真效率和分层多树算法的应用方面仍有以下问题值得进一步研究。

（1）*扩展集合通信算法的建模范围。* 在昇腾 AI 集群的分布式训练中，HCCL 可根据参与卡数、互连拓扑和数据量为同一算子选择不同的通信算法。本文的建模组件尚未覆盖 Slim Ring、AIV 等算法。当训练任务采用这些算法时，仿真框架难以还原各卡的收发次序及同步关系。后续可根据这些算法的适用条件完善算法选择规则，按照各算法的分片方式和调度流程生成逐卡原子操作序列，并结合 HCCL 执行日志核对各卡的收发对象、数据量及操作顺序。

（2）*支持 HCCS 链路的网络仿真。* 本文采用时延带宽模型估算 HCCS 链路的传输耗时，通过这种方式仿真无法考虑到机内HCCS链路的竞争情况，例如在 910C 超节点内，多张卡同时向其他服务器发送数据时，多条通信流可能共用一级交换机至二级交换机的同一条上行链路，此时按固定带宽分别计算各流的传输耗时难以反映链路竞争对分片到达时间的影响。后续可以将机内的SDMA协议在仿真后端中实现，对HCCS链路上的流量控制和拥塞算法进行建模，将机内数据发送操作作为仿真事件处理，进而提高集合通信算法的仿真精度。

（3）*扩展和优化分层多树算法。* 本文以 AllReduce 为例，设计并实现了分层多树算法。后续可将该算法推广到 ReduceScatter 和 AllGather等算法，并基于不同算子的通信特性，调整树的生成方式和跨机分片收发关系，也可以通过多流并行调度优化机内数据拷贝开销，通过这些方式提高分层多树算法的执行效率，进而提升大规模昇腾AI集群的分布式训练性能。