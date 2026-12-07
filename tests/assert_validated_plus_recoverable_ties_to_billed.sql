-- For lines with a contract, billed = validated + recoverable (+ any underbilling).
-- Validated spend should never be higher than what was actually billed.

select *
from {{ ref('fct_invoice_lines') }}
where validated_amount > line_amount + 0.01
