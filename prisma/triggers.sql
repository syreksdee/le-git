CREATE TABLE IF NOT EXISTS error_logs (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  source VARCHAR(255) NOT NULL,
  error_message TEXT NOT NULL,
  stack_trace LONGTEXT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS db_error_logs (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  table_name VARCHAR(64) NOT NULL,
  action_type VARCHAR(16) NOT NULL,
  error_code VARCHAR(20) NOT NULL,
  error_message TEXT NOT NULL,
  attempted_payload JSON NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS product_audit_logs (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  product_id INT NOT NULL,
  action_type VARCHAR(16) NOT NULL,
  old_data JSON NULL,
  new_data JSON NULL,
  changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  INDEX product_audit_logs_product_id_idx (product_id)
);

DROP TRIGGER IF EXISTS package_before_insert_validate;
DROP TRIGGER IF EXISTS package_before_update_validate;
DROP TRIGGER IF EXISTS package_after_insert_audit;
DROP TRIGGER IF EXISTS package_after_update_audit;
DROP TRIGGER IF EXISTS package_after_delete_audit;

DELIMITER //

CREATE TRIGGER package_before_insert_validate
BEFORE INSERT ON `Package`
FOR EACH ROW
BEGIN
  IF NEW.price <= 0 OR NEW.name IS NULL OR TRIM(NEW.name) = '' THEN
    INSERT INTO db_error_logs (
      table_name,
      action_type,
      error_code,
      error_message,
      attempted_payload
    )
    VALUES (
      'Package',
      'INSERT',
      '45000',
      'Package price must be greater than zero and name must not be empty',
      JSON_OBJECT('name', NEW.name, 'price', NEW.price)
    );
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Package price must be greater than zero and name must not be empty';
  END IF;
END//

CREATE TRIGGER package_before_update_validate
BEFORE UPDATE ON `Package`
FOR EACH ROW
BEGIN
  IF NEW.price <= 0 OR NEW.name IS NULL OR TRIM(NEW.name) = '' THEN
    INSERT INTO db_error_logs (
      table_name,
      action_type,
      error_code,
      error_message,
      attempted_payload
    )
    VALUES (
      'Package',
      'UPDATE',
      '45000',
      'Package price must be greater than zero and name must not be empty',
      JSON_OBJECT('id', NEW.id, 'name', NEW.name, 'price', NEW.price)
    );
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Package price must be greater than zero and name must not be empty';
  END IF;
END//

CREATE TRIGGER package_after_insert_audit
AFTER INSERT ON `Package`
FOR EACH ROW
BEGIN
  INSERT INTO product_audit_logs (
    product_id,
    action_type,
    old_data,
    new_data
  )
  VALUES (
    NEW.id,
    'INSERT',
    NULL,
    JSON_OBJECT(
      'id', NEW.id,
      'variantId', NEW.variantId,
      'sizeLabel', NEW.sizeLabel,
      'name', NEW.name,
      'pieceCount', NEW.pieceCount,
      'price', NEW.price
    )
  );
END//

CREATE TRIGGER package_after_update_audit
AFTER UPDATE ON `Package`
FOR EACH ROW
BEGIN
  INSERT INTO product_audit_logs (
    product_id,
    action_type,
    old_data,
    new_data
  )
  VALUES (
    NEW.id,
    'UPDATE',
    JSON_OBJECT(
      'id', OLD.id,
      'variantId', OLD.variantId,
      'sizeLabel', OLD.sizeLabel,
      'name', OLD.name,
      'pieceCount', OLD.pieceCount,
      'price', OLD.price
    ),
    JSON_OBJECT(
      'id', NEW.id,
      'variantId', NEW.variantId,
      'sizeLabel', NEW.sizeLabel,
      'name', NEW.name,
      'pieceCount', NEW.pieceCount,
      'price', NEW.price
    )
  );
END//

CREATE TRIGGER package_after_delete_audit
AFTER DELETE ON `Package`
FOR EACH ROW
BEGIN
  INSERT INTO product_audit_logs (
    product_id,
    action_type,
    old_data,
    new_data
  )
  VALUES (
    OLD.id,
    'DELETE',
    JSON_OBJECT(
      'id', OLD.id,
      'variantId', OLD.variantId,
      'sizeLabel', OLD.sizeLabel,
      'name', OLD.name,
      'pieceCount', OLD.pieceCount,
      'price', OLD.price
    ),
    NULL
  );
END//

DELIMITER ;
