{# Pseudonymisation par hachage salé (SHA-256). Donnée pseudonymisée = toujours une donnée personnelle au sens RGPD. #}
{% macro pseudonymize(col) -%}
    {%- set salt_file = env_var('MAA_PSEUDO_SALT_FILE', '') -%}
    {%- if execute and (not (salt_file | trim) or '://' in salt_file) -%}
        {{ exceptions.raise_compiler_error('Définissez MAA_PSEUDO_SALT_FILE vers un fichier local de sel.') }}
    {%- endif -%}
    sha256(concat((
        select case
            when count(*) = 1 and length(trim(min(salt))) > 0 then min(salt)
            else error('Le fichier de sel de pseudonymisation doit contenir une valeur unique et non vide.')
        end
        from (
            select rtrim(content, chr(13) || chr(10)) as salt
            from read_text({{ dbt.string_literal(dbt.escape_single_quotes(salt_file)) }})
        )
    ), '|', cast({{ col }} as varchar)))
{%- endmacro %}
