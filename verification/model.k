import std;
import template_jinja from "..";

fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}

fn main() {
    var idx: i64 = 0;
    for has_var in 2 {
        for strict in 2 {
            for cond_on in 2 {
                for close_if in 2 {
                    for bud_ok in 2 {
                        var ctx = template_jinja::Context { .. };
                        if has_var == 1 { assert(template_jinja::set_var(ctx, "x", "ok")); }
                        if cond_on == 1 { assert(template_jinja::set_var(ctx, "c", "1")); }
                        let tpl = if close_if == 1 { "{% if c %}val={{ x }}{% endif %}" } else { "{% if c %}val={{ x }}" };
                        let bud = if bud_ok == 1 { 64 } else { 2 };
                        // When cond_on==0, body is skipped so missing x and small budget don't trigger!
                        let body_ok = if cond_on == 0 { true } else { (has_var == 1 || strict == 0) && bud_ok == 1 };
                        let expected = close_if == 1 && body_ok;
                        var res = template_jinja::RenderResult { .. };
                        let rc = template_jinja::evaluate_block(tpl, ctx, strict == 1, bud, res);
                        let actual = rc == 0;
                        let post = if expected {
                            if cond_on == 0 { res.output[..] == "" }
                            else if has_var == 1 { res.output[..] == "val=ok" }
                            else { res.output[..] == "val=" }
                        } else {
                            res.steps == 0 && rc != 0
                        };
                        law(idx, expected, actual, post);
                        idx += 1;
                    }
                }
            }
        }
    }
    var ctx2 = template_jinja::Context { .. };
    assert(template_jinja::set_var(ctx2, "u", "ab"));
    var r2 = template_jinja::RenderResult { .. };
    let rc2 = template_jinja::evaluate_block("{# c #}{% if nope %}x{% else %}{{ u | upper }}{% endif %}", ctx2, true, 64, r2);
    let v_ok = template_jinja::validate_template("{% if a %}1{% else %}2{% endif %}") == 0 && template_jinja::has_var(ctx2, "u");
    template_jinja::clear_context(ctx2);
    law(idx, true, rc2 == 0, r2.output[..] == "AB" && v_ok && !template_jinja::has_var(ctx2, "u"));
}
