import std;
import template_jinja from "..";

fn main() {
    var ctx = template_jinja::Context { .. };
    assert(template_jinja::set_var(ctx, "user", "<Roy>"));
    assert(template_jinja::set_var(ctx, "show", "1"));

    var res = template_jinja::RenderResult { .. };
    assert(template_jinja::evaluate_block("{% if show %}Hi {{ user }}!{% endif %}", ctx, true, 128, res) == 0);
    assert(res.output[..] == "Hi &lt;Roy&gt;!");

    // Strict mode rejects missing var
    let rc_m = template_jinja::evaluate_block("Hello {{ missing }}", ctx, true, 128, res);
    assert(rc_m == 2 && template_jinja::jinja_diagnostic(rc_m) == "undefined_variable");

    // Non-strict mode renders empty
    assert(template_jinja::evaluate_block("Hello {{ missing }}", ctx, false, 128, res) == 0 && res.output[..] == "Hello ");
    print("E2E OK");
}
