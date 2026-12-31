CREATE DATABASE IF NOT EXISTS gteshop;
USE gteshop;
CREATE TABLE IF NOT EXISTS products (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  price DECIMAL(10,2) NOT NULL
);
INSERT INTO products (name, price) VALUES
('Laptop', 45000.00),
('Wireless Mouse', 799.00),
('Mechanical Keyboard', 2499.00),
('Headphones', 1999.00),
('USB Drive', 599.00);
SELECT * FROM products;

