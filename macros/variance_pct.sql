{% macro variance_pct(actual, expected) -%}
    round({{ safe_divide('(' ~ actual ~ ') - (' ~ expected ~ ')', expected) }}, 4)
{%- endmacro %}
