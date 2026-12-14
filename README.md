# async-fifo
Parameterized Asynchronous FIFO Design and Verification in Verilog

## D09 · V1.0 恢复版

默认配置为 8 × 32 位，采用双时钟存储、格雷码指针和双向两级同步器。

- [Verilog 源码](rtl/async_fifo.v)
- [接口与时序规格](docs/design/D09.md)

本版根据 D09 冻结记录分段恢复，部分声明、读指针寄存器和排版按设计补齐。尚未完成 RTL 仿真和 CDC 检查。在仓库根目录执行 `sha256sum -c SHA256SUMS` 可核对源码与恢复版归档是否一致。
