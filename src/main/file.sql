CREATE TABLE customers (
                           id SERIAL PRIMARY KEY,
                           name VARCHAR(100),
                           phone VARCHAR(20) UNIQUE
);

INSERT INTO customers (name, phone) VALUES
                                        ('Айбек', '0777000001'),
                                        ('Айгүл', '0777000002');

CREATE TABLE products1 (
                           id SERIAL PRIMARY KEY,
                           name VARCHAR(100),
                           price DECIMAL(10, 2)
);

INSERT INTO products1 (name, price) VALUES
                                        ('Кофе', 150.00),
                                        ('Круассан', 100.00),
                                        ('Чай', 80.00);

CREATE TABLE orders1 (
                         id SERIAL PRIMARY KEY,
                         customer_id INT REFERENCES customers(id),
                         order_date TIMESTAMP DEFAULT NOW()
);

INSERT INTO orders1 (customer_id) VALUES
                                      (1),
                                      (2);


CREATE TABLE order_items1 (
                              id SERIAL PRIMARY KEY,
                              order_id INT REFERENCES orders(id),
                              product_id INT REFERENCES products(id),
                              quantity INT CHECK (quantity > 0)
);

INSERT INTO order_items1 (order_id, product_id, quantity) VALUES
                                                              (1, 1, 2),
                                                              (1, 2, 1);


INSERT INTO order_items1 (order_id, product_id, quantity) VALUES
    (2, 3, 1);

--Функцияны тузуу

CREATE OR REPLACE FUNCTION get_order_total(orderId INT)
    RETURNS NUMERIC AS $$
BEGIN
RETURN (
    SELECT COALESCE(SUM(p.price * oi.quantity), 0)
    FROM order_items1 oi
             JOIN products1 p ON oi.product_id = p.id
    WHERE oi.order_id = orderId
);
END;
$$ LANGUAGE plpgsql;

--Процедураны тузуу
CREATE OR REPLACE PROCEDURE create_order(
    p_phone VARCHAR,
    p_product_ids INT[],
    p_quantities INT[]
)
    LANGUAGE plpgsql
AS $$
DECLARE
cust_id INT;
    new_order_id INT;
    i INT;
BEGIN
        IF array_length(p_product_ids, 1) <> array_length(p_quantities, 1) THEN
            RAISE EXCEPTION 'Количество товаров и их кол-во не совпадают';
END IF;

        --  клиенти табабыз жок болсо жыны тузобуз
SELECT id INTO cust_id FROM customers WHERE phone = p_phone;
IF cust_id IS NULL THEN
            INSERT INTO customers (phone) VALUES (p_phone) RETURNING id INTO cust_id;
END IF;

--заказды тузуу
INSERT INTO orders1 (customer_id) VALUES (cust_id) RETURNING id INTO new_order_id;

FOR i IN 1..array_length(p_product_ids, 1) LOOP
                IF p_quantities[i] <= 0 THEN
                    RAISE EXCEPTION 'Количество товара должно быть больше 0';
END IF;

INSERT INTO order_items1 (order_id, product_id, quantity)
VALUES (new_order_id, p_product_ids[i], p_quantities[i]);
END LOOP;
END;
$$;

call create_order(
     '0507771233',
     array[1,2],
     array[2,1]
     );

select get_order_total((select max(id) from orders1));
--Создать пользователя
CREATE USER cafe_reader WITH PASSWORD 'reader123';

-- Дать права только на чтение
GRANT CONNECT ON DATABASE postgres TO cafe_reader;
GRANT USAGE ON SCHEMA public TO cafe_reader;
GRANT SELECT ON customers, products, orders TO cafe_reader;

--Процедураны чакыруу
CALL create_order(
        '0777123456',
        ARRAY[1, 2],
        ARRAY[2, 1]
     );


select * from customers;
select * from products1;
select * from orders1;

select get_order_total(1);

select get_order_total(2);
