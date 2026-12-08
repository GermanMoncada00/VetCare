-- ============================================================================
-- VetCare - 08: Migración Idempotente para Imágenes de Medicamentos
-- Motor: MySQL 8.0+ | Esquema: vetcare
-- Agrega la columna `ruta_imagen VARCHAR(255) NULL` a `medicamento` si no
-- existe y actualiza los procedimientos almacenados de medicamento para
-- guardar y consultar únicamente rutas relativas (ej. imagenes_medicamentos/...)
-- ============================================================================

USE `vetcare`;

DROP PROCEDURE IF EXISTS `sp_migrar_medicamento_ruta_imagen`;

DELIMITER $$

CREATE PROCEDURE `sp_migrar_medicamento_ruta_imagen`()
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = 'medicamento'
          AND COLUMN_NAME = 'ruta_imagen'
    ) THEN
        ALTER TABLE `medicamento`
            ADD COLUMN `ruta_imagen` VARCHAR(255) NULL DEFAULT NULL AFTER `fecha_vencimiento`;
    END IF;
END$$

DELIMITER ;

CALL `sp_migrar_medicamento_ruta_imagen`();
DROP PROCEDURE IF EXISTS `sp_migrar_medicamento_ruta_imagen`;

-- ============================================================================
-- Procedimientos almacenados de MEDICAMENTO actualizados con `ruta_imagen`
-- ============================================================================
DELIMITER $$

DROP PROCEDURE IF EXISTS `sp_medicamento_listar`$$
CREATE PROCEDURE `sp_medicamento_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        id_medicamento, nombre_medicamento, presentacion, descripcion,
        fecha_fabricacion, fecha_vencimiento, ruta_imagen, activo
    FROM medicamento
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY nombre_medicamento ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_medicamento_obtener_por_id`$$
CREATE PROCEDURE `sp_medicamento_obtener_por_id`(IN p_id_medicamento INT)
BEGIN
    SELECT
        id_medicamento, nombre_medicamento, presentacion, descripcion,
        fecha_fabricacion, fecha_vencimiento, ruta_imagen, activo
    FROM medicamento
    WHERE id_medicamento = p_id_medicamento;
END$$

DROP PROCEDURE IF EXISTS `sp_medicamento_buscar`$$
CREATE PROCEDURE `sp_medicamento_buscar`(
    IN p_termino VARCHAR(100),
    IN p_incluir_inactivos TINYINT
)
BEGIN
    DECLARE v_like VARCHAR(105);
    SET v_like = CONCAT('%', TRIM(COALESCE(p_termino, '')), '%');

    SELECT
        id_medicamento, nombre_medicamento, presentacion, descripcion,
        fecha_fabricacion, fecha_vencimiento, ruta_imagen, activo
    FROM medicamento
    WHERE (COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1)
      AND (
          nombre_medicamento LIKE v_like
          OR COALESCE(presentacion, '') LIKE v_like
          OR COALESCE(descripcion, '') LIKE v_like
      )
    ORDER BY nombre_medicamento ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_medicamento_insertar`$$
CREATE PROCEDURE `sp_medicamento_insertar`(
    IN p_nombre_medicamento VARCHAR(100),
    IN p_presentacion VARCHAR(80),
    IN p_descripcion VARCHAR(200),
    IN p_fecha_fabricacion DATE,
    IN p_fecha_vencimiento DATE,
    IN p_ruta_imagen VARCHAR(255),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_medicamento, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del medicamento es obligatorio.';
    END IF;
    IF p_fecha_fabricacion IS NULL OR p_fecha_vencimiento IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Las fechas de fabricación y vencimiento son obligatorias.';
    END IF;
    IF p_fecha_vencimiento <= p_fecha_fabricacion THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de vencimiento debe ser posterior a la fecha de fabricación.';
    END IF;
    IF EXISTS (SELECT 1 FROM medicamento WHERE nombre_medicamento = TRIM(p_nombre_medicamento)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe un medicamento con ese nombre.';
    END IF;

    INSERT INTO medicamento (
        nombre_medicamento, presentacion, descripcion,
        fecha_fabricacion, fecha_vencimiento, ruta_imagen, activo
    ) VALUES (
        TRIM(p_nombre_medicamento), NULLIF(TRIM(p_presentacion), ''), NULLIF(TRIM(p_descripcion), ''),
        p_fecha_fabricacion, p_fecha_vencimiento, NULLIF(TRIM(p_ruta_imagen), ''), 1
    );

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_medicamento_actualizar`$$
CREATE PROCEDURE `sp_medicamento_actualizar`(
    IN p_id_medicamento INT,
    IN p_nombre_medicamento VARCHAR(100),
    IN p_presentacion VARCHAR(80),
    IN p_descripcion VARCHAR(200),
    IN p_fecha_fabricacion DATE,
    IN p_fecha_vencimiento DATE,
    IN p_ruta_imagen VARCHAR(255)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM medicamento WHERE id_medicamento = p_id_medicamento) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El medicamento no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_medicamento, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del medicamento es obligatorio.';
    END IF;
    IF p_fecha_fabricacion IS NULL OR p_fecha_vencimiento IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Las fechas de fabricación y vencimiento son obligatorias.';
    END IF;
    IF p_fecha_vencimiento <= p_fecha_fabricacion THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de vencimiento debe ser posterior a la fecha de fabricación.';
    END IF;
    IF EXISTS (
        SELECT 1 FROM medicamento
        WHERE nombre_medicamento = TRIM(p_nombre_medicamento) AND id_medicamento <> p_id_medicamento
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otro medicamento con ese nombre.';
    END IF;

    UPDATE medicamento
    SET nombre_medicamento = TRIM(p_nombre_medicamento),
        presentacion = NULLIF(TRIM(p_presentacion), ''),
        descripcion = NULLIF(TRIM(p_descripcion), ''),
        fecha_fabricacion = p_fecha_fabricacion,
        fecha_vencimiento = p_fecha_vencimiento,
        ruta_imagen = NULLIF(TRIM(p_ruta_imagen), '')
    WHERE id_medicamento = p_id_medicamento;
END$$

DROP PROCEDURE IF EXISTS `sp_medicamento_actualizar_imagen`$$
CREATE PROCEDURE `sp_medicamento_actualizar_imagen`(
    IN p_id_medicamento INT,
    IN p_ruta_imagen VARCHAR(255)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM medicamento WHERE id_medicamento = p_id_medicamento) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El medicamento no existe.';
    END IF;

    UPDATE medicamento
    SET ruta_imagen = NULLIF(TRIM(p_ruta_imagen), '')
    WHERE id_medicamento = p_id_medicamento;
END$$

DELIMITER ;
