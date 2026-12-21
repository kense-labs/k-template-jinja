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

    // Quote escaping, false-if skipping, unclosed/unbalanced tags, step budget & diagnostics
    assert(!template_jinja::set_var(ctx, "", "x"));
    assert(template_jinja::set_var(ctx, "q", "a\"b"));
    assert(template_jinja::set_var(ctx, "off", "0"));
    assert(template_jinja::evaluate_block("{% if off %}{{ user }}{% endif %}{{ q }}", ctx, true, 128, res) == 0 && res.output[..] == "a&quot;b");
    var big: u8[>..] = [];
    for i in 130 { big.push(97); }
    assert(template_jinja::evaluate_block(big[..], ctx, true, 255, res) == 3);
    assert(template_jinja::evaluate_block("{{ unclosed", ctx, true, 128, res) == 1);
    assert(template_jinja::evaluate_block("{% unclosed", ctx, true, 128, res) == 1);
    assert(template_jinja::evaluate_block("{% if show %}{% if show %}{% endif %}", ctx, true, 128, res) == 4);
    assert(template_jinja::evaluate_block("{% endif %}", ctx, true, 128, res) == 4);
    assert(template_jinja::evaluate_block("{% if show %}hi", ctx, true, 128, res) == 4);
    assert(template_jinja::jinja_diagnostic(3) == "budget_exceeded");
    assert(template_jinja::jinja_diagnostic(4) == "unbalanced_if_block");

    // Else branch, comments, filters, has_var, validate_template, clear_context
    assert(template_jinja::has_var(ctx, "user") && !template_jinja::has_var(ctx, "nope"));
    assert(template_jinja::evaluate_block("{# comment #}{% if off %}A{% else %}{{ user | upper }}{% endif %}", ctx, true, 128, res) == 0);
    assert(res.output[..] == "&lt;ROY&gt;");
    assert(template_jinja::evaluate_block("{{ user | safe }}", ctx, true, 128, res) == 0 && res.output[..] == "<Roy>");
    assert(template_jinja::validate_template("{% if a %}1{% else %}2{% endif %}{# c #}") == 0);
    assert(template_jinja::validate_template("{% else %}") == 4);
    template_jinja::clear_context(ctx);
    assert(!template_jinja::has_var(ctx, "user"));
    print("E2E OK");
}
