-- Matches every invoice line to the contract rate in effect for its
-- service month and flags pricing exceptions.

with lines as (
    select * from {{ ref('stg_invoice_lines') }}
),

contracts as (
    select * from {{ ref('stg_contract_rates') }}
),

matched as (
    select
        l.*,
        c.contract_id,
        c.contracted_rate
    from lines l
    left join contracts c
        on  l.site_id     = c.site_id
        and l.vendor_id   = c.vendor_id
        and l.category_id = c.category_id
        and l.service_month between c.effective_start_date and c.effective_end_date
),

-- same site / vendor / service / month / quantity / amount billed more than
-- once. the earliest invoice is treated as the original.
dupe_check as (
    select
        *,
        row_number() over (
            partition by site_id, vendor_id, category_id, service_month, quantity, line_amount
            order by invoice_date, invoice_line_id
        ) as billing_occurrence
    from matched
),

flagged as (
    select
        *,
        round(quantity * contracted_rate, 2)                  as expected_amount,
        round(line_amount - quantity * billed_rate, 2)        as extension_difference,

        billing_occurrence > 1                                as is_duplicate,
        contract_id is null                                   as is_missing_contract,
        coalesce(
            billed_rate > contracted_rate * (1 + {{ var('rate_tolerance_pct') }}),
            false
        )                                                     as is_rate_over_contract,
        abs(line_amount - quantity * billed_rate) > {{ var('amount_tolerance') }}
                                                              as is_extension_error
    from dupe_check
)

select
    invoice_line_id,
    invoice_id,
    invoice_date,
    service_month,
    client_id,
    site_id,
    vendor_id,
    category_id,
    rate_type,
    contract_id,
    quantity,
    billed_rate,
    contracted_rate,
    line_amount,
    expected_amount,
    extension_difference,
    billing_occurrence,
    is_duplicate,
    is_missing_contract,
    is_rate_over_contract,
    is_extension_error,

    case
        when is_duplicate          then 'duplicate_billing'
        when is_missing_contract   then 'no_active_contract'
        when is_rate_over_contract then 'rate_over_contract'
        when is_extension_error    then 'extension_error'
        else 'none'
    end as exception_type,

    -- amount that could be credited back by the vendor
    case
        when is_duplicate        then line_amount
        when is_missing_contract then 0
        else greatest(line_amount - expected_amount, 0)
    end as recoverable_amount,

    -- spend used for baselining: duplicates removed, overbilling not
    -- removed for missing contracts since there is no rate to compare to
    case
        when is_duplicate        then 0
        when is_missing_contract then line_amount
        else least(line_amount, expected_amount)
    end as validated_amount

from flagged
