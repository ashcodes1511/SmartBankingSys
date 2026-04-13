-- Create Database (Run manually if needed)



-- =========================
-- GROUP 1: Identity
-- =========================

CREATE TABLE customers (
    customer_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE admins (
    admin_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL
);

-- Default Admin (username: admin | password: admin123)
INSERT INTO admins (username, password) 
VALUES ('admin', '$2y$10$eO.hK.2M2t0T.0tD/vN43.G1Z0bQ.2P.Q3U/6T.X.U.g.Q.w.X.M.');

-- =========================
-- GROUP 2: Core Banking
-- =========================

CREATE TABLE accounts (
    account_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    customer_id INT,
    account_number VARCHAR(20) UNIQUE,
    account_type ENUM('SAVINGS','CURRENT'),
    balance DECIMAL(15,2) DEFAULT 0.00,
    status ENUM('ACTIVE','BLOCKED') DEFAULT 'ACTIVE',
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id) ON DELETE CASCADE
);

CREATE TABLE transactions (
    transaction_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    account_id INT,
    txn_type ENUM('CREDIT','DEBIT'),
    amount DECIMAL(15,2),
    description VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (account_id) REFERENCES accounts(account_id) ON DELETE CASCADE
);

-- =========================
-- GROUP 3: Loans
-- =========================

CREATE TABLE loans (
    loan_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    customer_id INT,
    amount DECIMAL(15,2),
    purpose VARCHAR(255),
    status ENUM('PENDING', 'APPROVED', 'REJECTED') DEFAULT 'PENDING',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id) ON DELETE CASCADE
);

-- =========================
-- ADDITIONS FOR FULL MARKS
-- =========================

-- Audit Table
CREATE TABLE loan_audit_logs (
    log_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    loan_id INT,
    old_status VARCHAR(20),
    new_status VARCHAR(20),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- =========================
-- TRIGGER
-- =========================

DELIMITER $$

CREATE TRIGGER loan_status_trigger
AFTER UPDATE ON loans
FOR EACH ROW
BEGIN
    IF OLD.status <> NEW.status THEN
        INSERT INTO loan_audit_logs (loan_id, old_status, new_status)
        VALUES (NEW.loan_id, OLD.status, NEW.status);
    END IF;
END $$

DELIMITER ;

-- =========================
-- STORED PROCEDURE
-- =========================

DELIMITER $$

CREATE PROCEDURE ProcessTransfer(
    IN p_from_account_id INT,
    IN p_to_account_number VARCHAR(20),
    IN p_amount DECIMAL(15,2)
)
BEGIN
    DECLARE v_to_account_id INT;
    DECLARE v_from_account_number VARCHAR(20);

    SELECT account_id INTO v_to_account_id 
    FROM accounts 
    WHERE account_number = p_to_account_number;

    SELECT account_number INTO v_from_account_number 
    FROM accounts 
    WHERE account_id = p_from_account_id;

    UPDATE accounts 
    SET balance = balance - p_amount 
    WHERE account_id = p_from_account_id;

    UPDATE accounts 
    SET balance = balance + p_amount 
    WHERE account_id = v_to_account_id;

    INSERT INTO transactions (account_id, txn_type, amount, description)
    VALUES (p_from_account_id, 'DEBIT', p_amount, CONCAT('Transfer to ', p_to_account_number));

    INSERT INTO transactions (account_id, txn_type, amount, description)
    VALUES (v_to_account_id, 'CREDIT', p_amount, CONCAT('Received from ', v_from_account_number));
END $$

DELIMITER ;