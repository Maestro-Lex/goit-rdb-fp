-- 1 --

CREATE SCHEMA IF NOT EXISTS pandemic;

USE pandemic;

SELECT *
FROM infectious_cases;

SELECT COUNT(*)
FROM infectious_cases;

-- 2 --

-- Створюємо дублікат таблиці infectious_cases для подальших перетворень
DROP TABLE IF EXISTS new_infectious_cases;
CREATE TABLE IF NOT EXISTS new_infectious_cases LIKE infectious_cases;
INSERT INTO new_infectious_cases SELECT * FROM infectious_cases;

SELECT *
FROM new_infectious_cases;

SELECT COUNT(*)
FROM new_infectious_cases;

-- Обробка даних та приведення їх типів у відповідність з обробкою NULL-значень
-- Через помилку 1175 тимчасов відключимо безпечний режим для модифікації даних в таблиці
SET SQL_SAFE_UPDATES = 0;
-- замінюємо пусті значення в ячейках на NULL
UPDATE new_infectious_cases
SET
	Year = NULLIF(Year, ''),
	number_yaws = NULLIF(number_yaws, ''),
    polio_cases = NULLIF(polio_cases, ''),
    cases_guinea_worm = NULLIF(cases_guinea_worm, ''),
    Number_rabies = NULLIF(Number_rabies, ''),
    Number_malaria = NULLIF(Number_malaria, ''),
    Number_hiv = NULLIF(Number_hiv, ''),
    Number_tuberculosis = NULLIF(Number_tuberculosis, ''),
    Number_smallpox = NULLIF(Number_smallpox, ''),
    Number_cholera_cases = NULLIF(Number_cholera_cases, '')
;
SET SQL_SAFE_UPDATES = 1;

-- Преобразуємо типи даних
ALTER TABLE new_infectious_cases
	MODIFY COLUMN Year INT,
	MODIFY COLUMN number_yaws INT,
    MODIFY COLUMN polio_cases INT,
    MODIFY COLUMN cases_guinea_worm INT,
    MODIFY COLUMN Number_rabies DECIMAL(12, 3),
    MODIFY COLUMN Number_malaria DECIMAL(12, 3),
    MODIFY COLUMN Number_hiv DECIMAL(12, 3),
    MODIFY COLUMN Number_tuberculosis DECIMAL(12, 3),
    MODIFY COLUMN Number_smallpox DECIMAL(12, 3),
    MODIFY COLUMN Number_cholera_cases DECIMAL(12, 3)
;

-- Створюємо таблицю для зберігання відомостей по Entity
DROP TABLE IF EXISTS entities;
CREATE TABLE IF NOT EXISTS entities(
	id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(45) NOT NULL,
    code VARCHAR(45)
) ENGINE=InnoDB AUTO_INCREMENT = 1;

INSERT INTO entities(name, code)
SELECT DISTINCT Entity, Code
FROM new_infectious_cases;

SELECT *
FROM entities;

SELECT COUNT(*)
FROM entities;

-- Додаємо унікальні ключі та ідентифікатор entity_id до таблиці new_infectious_cases
-- При додані ідентифікаторів порядок рядків в табліци буде змінений
ALTER TABLE new_infectious_cases 
	ADD COLUMN id INT NOT NULL AUTO_INCREMENT FIRST,
	ADD PRIMARY KEY (id),
	ADD COLUMN entity_id INT NOT NULL AFTER id;

SET SQL_SAFE_UPDATES = 0;
-- заповнюємо entity_id відповідними значеннями
UPDATE new_infectious_cases
JOIN entities
	ON entities.name = new_infectious_cases.Entity 
	AND entities.code = new_infectious_cases.Code
SET
	new_infectious_cases.entity_id = entities.id;
SET SQL_SAFE_UPDATES = 1;

-- Видаляемо з new_infectious_cases стовпці Entity та Code
ALTER TABLE new_infectious_cases
	DROP COLUMN Entity,
    DROP COLUMN Code;

SELECT *
FROM new_infectious_cases
ORDER BY entity_id;

SELECT COUNT(*)
FROM new_infectious_cases;

-- 3 --

SELECT
	new_infectious_cases.entity_id AS entity_id,
    entities.name AS country,
    entities.code AS code,
    ROUND(AVG(new_infectious_cases.number_rabies), 3) AS avg_rabies,
    MIN(new_infectious_cases.number_rabies) AS min_rabies,
    MAX(new_infectious_cases.number_rabies) AS max_rabies,
    SUM(new_infectious_cases.number_rabies) AS sum_rabies
FROM new_infectious_cases
JOIN entities
	ON entities.id = new_infectious_cases.entity_id
WHERE new_infectious_cases.Number_rabies IS NOT NULL
GROUP BY entity_id
ORDER BY avg_rabies DESC
LIMIT 10;

-- 4 --

SELECT
	entity_id,
    Year,
    MAKEDATE(year, 1) AS full_date,
    CURDATE() AS cur_date,
    TIMESTAMPDIFF(YEAR, MAKEDATE(Year, 1), CURDATE()) AS years_diff
FROM new_infectious_cases
ORDER BY entity_id;

-- 5 --

DROP FUNCTION IF EXISTS years_diff;

DELIMITER //

CREATE FUNCTION years_diff(year INT) 
RETURNS INT
NO SQL
DETERMINISTIC
BEGIN
    DECLARE start_date DATE;
    SET start_date = MAKEDATE(year, 1);
    RETURN TIMESTAMPDIFF(YEAR, start_date, CURDATE());
END //

DELIMITER ;

SELECT 
	entity_id,
    Year,
    MAKEDATE(year, 1) AS full_date,
    CURDATE() AS cur_date,
    years_diff(Year) AS Years_Ago
FROM new_infectious_cases
ORDER BY entity_id;