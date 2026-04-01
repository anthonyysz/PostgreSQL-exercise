/* Creating our get_month function to extract the month from the timestamp */
CREATE OR REPLACE FUNCTION get_month(rental_date TIMESTAMP)
	RETURNS INT
	AS $$
		SELECT EXTRACT(month FROM rental_date)::INT;
	$$ LANGUAGE sql;
--SELECT get_month(TIMESTAMP '2026-03-18');

/* Dropping any existing detailed_table, creating a new one */
DROP TABLE IF EXISTS detailed_table;
CREATE TABLE detailed_table(
	category VARCHAR(25),
	amount NUMERIC(5,2),
	month INT
);
--SELECT * FROM detailed_table; --Testing to make sure an empty table exists

/* Doing the same for the summary table */
DROP TABLE IF EXISTS summary_table;
CREATE TABLE summary_table(
	month_category VARCHAR(25),
	month_sales NUMERIC(5,2)
);
--SELECT * FROM summary_table; --Testing to make sure an empty table exists

/* Creating a procedure to populate the detailed table */
CREATE OR REPLACE PROCEDURE populate_detailed()
	AS $$
	BEGIN
		DELETE FROM detailed_table;
		INSERT INTO detailed_table (category, month, amount)
			SELECT
				cat.name AS "Category",
				pay.amount AS "Amount",
				get_month(CAST(r.rental_date AS TIMESTAMP)) AS "Date"
			FROM category AS cat

			RIGHT JOIN film_category AS fc
			ON cat.category_id = fc.category_id
			RIGHT JOIN inventory AS i
			ON fc.film_id = i.film_id
			RIGHT JOIN rental AS r
			ON i.inventory_id = r.inventory_id
			RIGHT JOIN payment AS pay
			ON r.rental_id = pay.rental_id;

			/* In practice, this would need a WHERE command to dictate that we are not using old data.
			That command has been omitted from this exercise since the data is outdated. */

		RETURN;
	END;
	$$ LANGUAGE plpgsql;

/* Creating a function to populate the summary table;
grouping the table by category and only including data from the selected month */
CREATE OR REPLACE FUNCTION summary_update()
	RETURNS TRIGGER
	AS $$
	BEGIN
		DELETE FROM summary_table;
		INSERT INTO summary_table (month_category, month_sales)
			SELECT category, sum(amount) AS total
			FROM detailed_table
			WHERE month = 6
			GROUP BY category
			ORDER BY total DESC;
		RETURN NEW;
	END;
	$$ LANGUAGE plpgsql;

/* Dropping summary_trigger if it exists, creating a new one */
DROP TRIGGER IF EXISTS summary_trigger ON detailed_table;
CREATE TRIGGER summary_trigger
AFTER INSERT OR DELETE OR UPDATE
ON detailed_table
FOR EACH STATEMENT
EXECUTE PROCEDURE summary_update();

CREATE OR REPLACE PROCEDURE refresh_tables()
	AS $$ BEGIN
		DELETE FROM detailed_table;
		DELETE FROM summary_table;

		CALL populate_detailed();
		RETURN;
	END;
	$$ LANGUAGE plpgsql;

CALL refresh_tables();

--SELECT * FROM detailed_table;
--SELECT * FROM summary_table;




