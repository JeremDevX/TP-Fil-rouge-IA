{# Âge révolu à une date donnée, regroupé en tranches. #}
{% macro tranche_age(naissance, a_la_date) -%}
    case
        when {{ naissance }} is null or {{ a_la_date }} is null or {{ naissance }} > {{ a_la_date }} then null
        when date_sub('year', {{ naissance }}, {{ a_la_date }}) < 18 then '<18'
        when date_sub('year', {{ naissance }}, {{ a_la_date }}) < 26 then '18-25'
        when date_sub('year', {{ naissance }}, {{ a_la_date }}) < 40 then '26-39'
        when date_sub('year', {{ naissance }}, {{ a_la_date }}) < 60 then '40-59'
        else '60+'
    end
{%- endmacro %}
