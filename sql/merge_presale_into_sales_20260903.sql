-- Presale is no longer a separate business category.
-- Merge historical presale counters into regular sales counters.
UPDATE movie_daily_sales_summary
SET regular_ticket_count = regular_ticket_count + presale_ticket_count,
    regular_box_office = regular_box_office + presale_box_office,
    presale_ticket_count = 0,
    presale_box_office = 0;
