# 有限域契约验证

- 实现提交 `0830ad2f39d5decd7114eabf8e3dbb86e0060ac5`，工具 `k v0.8.5 (runtime 05df1a2ae2ee)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为Jinja 风格表达式模板求值，支持 {{ var }} 插值、HTML 自动转义、{% if var %}...{% endif %} 条件块与步骤/输出预算控制。
- [独立判据及枚举](model.k) 生成 32 个观察值，期望为真的有 11 个，为假的有 21 个。
- 输入边界为覆盖变量插值、缺失变量、条件块真/假、未闭合标签与输出预算超限共 32 组样本。
- 契约文件 SHA-256 为 `b23b6cc49fab01f6206488cbf7b0e7bc4d7b8f0f81d79abe8ab6491f438009bd`。

## 结果

```text
states: 63 generated, 32 distinct, 0 left on queue, depth 2
actions (times enabled): Done=31 Evaluate=31
VERDICT: PASS
states: 65 generated, 33 distinct, 0 left on queue, depth 2
actions (times enabled): Done=32 Evaluate=32
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `if !found && strict {` 改为 `if !found && strict && false {` 后，第 15 号观察值出现反例。预期 0，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
