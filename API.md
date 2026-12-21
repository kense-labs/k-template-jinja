# 表达式模板接口草案

建议导入名为 `template_jinja`。以下为讨论用伪签名，未承诺 K ABI。

```text
set_var(ctx: Context&, k: const u8[:], v: const u8[:]) -> bool
lookup_var(ctx: Context&, k: const u8[:]) -> const u8[:], bool
has_var(ctx: Context&, k: const u8[:]) -> bool
clear_context(ctx: Context&)
validate_template(tpl: const u8[:]) -> i64
evaluate_block(tpl: const u8[:], ctx: Context&, strict: bool, max_out: i64, out: RenderResult&) -> i64
jinja_diagnostic(rc: i64) -> const u8[:]
```

| 契约 | 含义 |
| --- | --- |
| 输入 | 模板源与变量表，首个夹具使用「为表达式模板构造最小有效模板源与变量表，调用 evaluate_block。对照组覆盖空变量、嵌套列表和带引号数据」 |
| 成功 | 返回渲染结果及诊断，可按[验收用例](ACCEPTANCE.md)复核 |
| 失败 | 保留错误分类和出错上下文。递归超过预算时停止 |
| 生命周期 | 调用方持有输入。跨调用保存的数据须显式复制或转移所有权 |
