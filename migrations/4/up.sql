-- Drop and recreate the views correctly

DROP MATERIALIZED VIEW stats_items;
CREATE MATERIALIZED VIEW stats_items AS
    -- fortunately, if there are no results, the average_grade is NULL (no 'divide by 0' crash)
    SELECT user_id, item_id, round(AVG(grade)) AS average_grade
    FROM results
    GROUP BY user_id, item_id
;

DROP MATERIALIZED VIEW stats_quizs;
CREATE MATERIALIZED VIEW stats_quizs AS
    -- fortunately, if there are no results, the average_grade is NULL (no 'divide by 0' crash)
    SELECT results.user_id, quiz_id, round(AVG(grade)) AS average_grade
    FROM results
        LEFT JOIN quiz_item_links ON quiz_item_links.item_id = results.item_id
    GROUP BY results.user_id, quiz_id
;
