-- ============================================================================
-- VetCare - 07: Migración Idempotente para Imágenes de Productos
-- Motor: MySQL 8.0+ | Esquema: vetcare
-- Agrega la columna `ruta_imagen VARCHAR(255) NULL` a `producto` si no existe
-- y actualiza los procedimientos almacenados del módulo de productos para
-- guardar y consultar únicamente rutas relativas (ej. imagenes_productos/...)
-- ============================================================================

USE `vetcare`;

DROP PROCEDURE IF EXISTS `sp_migrar_producto_ruta_imagen`;

DELIMITER $$

CREATE PROCEDURE `sp_migrar_producto_ruta_imagen`()
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = 'producto'
          AND COLUMN_NAME = 'ruta_imagen'
    ) THEN
        ALTER TABLE `producto`
            ADD COLUMN `ruta_imagen` VARCHAR(255) NULL DEFAULT NULL AFTER `precio_venta`;
    END IF;
END$$

DELIMITER ;

CALL `sp_migrar_producto_ruta_imagen`();
DROP PROCEDURE IF EXISTS `sp_migrar_producto_ruta_imagen`;

-- ============================================================================
-- Procedimientos almacenados de PRODUCTO actualizados con `ruta_imagen`
-- ============================================================================
DELIMITER $$

DROP PROCEDURE IF EXISTS `sp_producto_listar`$$
CREATE PROCEDURE `sp_producto_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        pr.id_producto,
        pr.nombre_producto,
        pr.descripcion,
        pr.tipo_medida,
        pr.precio_venta,
        pr.ruta_imagen,
        pr.estado,
        pr.proveedor_id_proveedor,
        prov.nombre_proveedor,
        pr.categoria_producto_id_categoria_producto,
        cp.nombre_categoria,
        COALESCE(sa.cantidad_actual, 0) AS cantidad_actual,
        COALESCE(sa.stock_minimo, 0.00) AS stock_minimo,
        COALESCE(sa.stock_maximo, 0.00) AS stock_maximo
    FROM producto pr
    INNER JOIN proveedor prov ON prov.id_proveedor = pr.proveedor_id_proveedor
    INNER JOIN categoria_producto cp ON cp.id_categoria_producto = pr.categoria_producto_id_categoria_producto
    LEFT JOIN stock_almacen sa ON sa.producto_id_producto = pr.id_producto AND sa.activo = 1
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR pr.estado = 1
    ORDER BY pr.nombre_producto ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_producto_obtener_por_id`$$
CREATE PROCEDURE `sp_producto_obtener_por_id`(IN p_id_producto INT)
BEGIN
    SELECT
        pr.id_producto,
        pr.nombre_producto,
        pr.descripcion,
        pr.tipo_medida,
        pr.precio_venta,
        pr.ruta_imagen,
        pr.estado,
        pr.proveedor_id_proveedor,
        prov.nombre_proveedor,
        pr.categoria_producto_id_categoria_producto,
        cp.nombre_categoria,
        COALESCE(sa.cantidad_actual, 0) AS cantidad_actual,
        COALESCE(sa.stock_minimo, 0.00) AS stock_minimo,
        COALESCE(sa.stock_maximo, 0.00) AS stock_maximo
    FROM producto pr
    INNER JOIN proveedor prov ON prov.id_proveedor = pr.proveedor_id_proveedor
    INNER JOIN categoria_producto cp ON cp.id_categoria_producto = pr.categoria_producto_id_categoria_producto
    LEFT JOIN stock_almacen sa ON sa.producto_id_producto = pr.id_producto AND sa.activo = 1
    WHERE pr.id_producto = p_id_producto;
END$$

DROP PROCEDURE IF EXISTS `sp_producto_buscar`$$
CREATE PROCEDURE `sp_producto_buscar`(
    IN p_termino VARCHAR(100),
    IN p_id_categoria INT,
    IN p_incluir_inactivos TINYINT
)
BEGIN
    DECLARE v_like VARCHAR(105);
    SET v_like = CONCAT('%', TRIM(COALESCE(p_termino, '')), '%');

    SELECT
        pr.id_producto,
        pr.nombre_producto,
        pr.descripcion,
        pr.tipo_medida,
        pr.precio_venta,
        pr.ruta_imagen,
        pr.estado,
        pr.proveedor_id_proveedor,
        prov.nombre_proveedor,
        pr.categoria_producto_id_categoria_producto,
        cp.nombre_categoria,
        COALESCE(sa.cantidad_actual, 0) AS cantidad_actual,
        COALESCE(sa.stock_minimo, 0.00) AS stock_minimo,
        COALESCE(sa.stock_maximo, 0.00) AS stock_maximo
    FROM producto pr
    INNER JOIN proveedor prov ON prov.id_proveedor = pr.proveedor_id_proveedor
    INNER JOIN categoria_producto cp ON cp.id_categoria_producto = pr.categoria_producto_id_categoria_producto
    LEFT JOIN stock_almacen sa ON sa.producto_id_producto = pr.id_producto AND sa.activo = 1
    WHERE (COALESCE(p_incluir_inactivos, 0) = 1 OR pr.estado = 1)
      AND (p_id_categoria IS NULL OR p_id_categoria = 0 OR pr.categoria_producto_id_categoria_producto = p_id_categoria)
      AND (
          pr.nombre_producto LIKE v_like
          OR COALESCE(pr.descripcion, '') LIKE v_like
          OR prov.nombre_proveedor LIKE v_like
          OR cp.nombre_categoria LIKE v_like
      )
    ORDER BY pr.nombre_producto ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_producto_insertar`$$
CREATE PROCEDURE `sp_producto_insertar`(
    IN p_nombre_producto VARCHAR(100),
    IN p_descripcion VARCHAR(255),
    IN p_tipo_medida VARCHAR(20),
    IN p_precio_venta DECIMAL(10,2),
    IN p_id_proveedor INT,
    IN p_id_categoria_producto INT,
    IN p_ruta_imagen VARCHAR(255),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_producto, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del producto es obligatorio.';
    END IF;
    IF TRIM(COALESCE(p_tipo_medida, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo de medida es obligatorio.';
    END IF;
    IF p_precio_venta IS NULL OR p_precio_venta < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio de venta debe ser mayor o igual a cero.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM proveedor WHERE id_proveedor = p_id_proveedor AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El proveedor no existe o está inactivo.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM categoria_producto WHERE id_categoria_producto = p_id_categoria_producto AND estado = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La categoría de producto no existe o está inactiva.';
    END IF;

    INSERT INTO producto (
        nombre_producto, descripcion, tipo_medida, precio_venta, ruta_imagen, estado,
        proveedor_id_proveedor, categoria_producto_id_categoria_producto
    ) VALUES (
        TRIM(p_nombre_producto), NULLIF(TRIM(p_descripcion), ''), TRIM(p_tipo_medida),
        p_precio_venta, NULLIF(TRIM(p_ruta_imagen), ''), 1, p_id_proveedor, p_id_categoria_producto
    );

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_producto_actualizar`$$
CREATE PROCEDURE `sp_producto_actualizar`(
    IN p_id_producto INT,
    IN p_nombre_producto VARCHAR(100),
    IN p_descripcion VARCHAR(255),
    IN p_tipo_medida VARCHAR(20),
    IN p_precio_venta DECIMAL(10,2),
    IN p_id_proveedor INT,
    IN p_id_categoria_producto INT,
    IN p_ruta_imagen VARCHAR(255)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM producto WHERE id_producto = p_id_producto) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El producto no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_producto, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del producto es obligatorio.';
    END IF;
    IF TRIM(COALESCE(p_tipo_medida, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo de medida es obligatorio.';
    END IF;
    IF p_precio_venta IS NULL OR p_precio_venta < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio de venta debe ser mayor o igual a cero.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM proveedor WHERE id_proveedor = p_id_proveedor) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El proveedor no existe.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM categoria_producto WHERE id_categoria_producto = p_id_categoria_producto) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La categoría de producto no existe.';
    END IF;

    UPDATE producto
    SET nombre_producto = TRIM(p_nombre_producto),
        descripcion = NULLIF(TRIM(p_descripcion), ''),
        tipo_medida = TRIM(p_tipo_medida),
        precio_venta = p_precio_venta,
        ruta_imagen = NULLIF(TRIM(p_ruta_imagen), ''),
        proveedor_id_proveedor = p_id_proveedor,
        categoria_producto_id_categoria_producto = p_id_categoria_producto
    WHERE id_producto = p_id_producto;
END$$

DROP PROCEDURE IF EXISTS `sp_producto_actualizar_imagen`$$
CREATE PROCEDURE `sp_producto_actualizar_imagen`(
    IN p_id_producto INT,
    IN p_ruta_imagen VARCHAR(255)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM producto WHERE id_producto = p_id_producto) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El producto no existe.';
    END IF;

    UPDATE producto
    SET ruta_imagen = NULLIF(TRIM(p_ruta_imagen), '')
    WHERE id_producto = p_id_producto;
END$$

DELIMITER ;
