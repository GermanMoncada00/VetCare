-- ============================================================================
-- VetCare - 05: Procedimientos Almacenados de Inventario, Facturación y Dashboard
-- Tablas: proveedor, producto, stock_almacen, factura, detalle_factura
--         + Analítica Dashboard (KPIs, Gráficos de Línea y Gráficos de Barras)
-- Motor: MySQL 8.0+ | Esquema: vetcare
-- ============================================================================

USE `vetcare`;

DELIMITER $$

-- ============================================================================
-- 31. PROVEEDOR (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_proveedor_listar`$$
CREATE PROCEDURE `sp_proveedor_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_proveedor, nombre_proveedor, numero_proveedor, activo
    FROM proveedor
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY nombre_proveedor ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_proveedor_obtener_por_id`$$
CREATE PROCEDURE `sp_proveedor_obtener_por_id`(IN p_id_proveedor INT)
BEGIN
    SELECT id_proveedor, nombre_proveedor, numero_proveedor, activo
    FROM proveedor
    WHERE id_proveedor = p_id_proveedor;
END$$

DROP PROCEDURE IF EXISTS `sp_proveedor_insertar`$$
CREATE PROCEDURE `sp_proveedor_insertar`(
    IN p_nombre_proveedor VARCHAR(100),
    IN p_numero_proveedor VARCHAR(25),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_proveedor, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del proveedor es obligatorio.';
    END IF;
    IF TRIM(COALESCE(p_numero_proveedor, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El número de contacto del proveedor es obligatorio.';
    END IF;

    INSERT INTO proveedor (nombre_proveedor, numero_proveedor, activo)
    VALUES (TRIM(p_nombre_proveedor), TRIM(p_numero_proveedor), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_proveedor_actualizar`$$
CREATE PROCEDURE `sp_proveedor_actualizar`(
    IN p_id_proveedor INT,
    IN p_nombre_proveedor VARCHAR(100),
    IN p_numero_proveedor VARCHAR(25)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM proveedor WHERE id_proveedor = p_id_proveedor) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El proveedor no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_proveedor, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del proveedor es obligatorio.';
    END IF;

    UPDATE proveedor
    SET nombre_proveedor = TRIM(p_nombre_proveedor),
        numero_proveedor = TRIM(p_numero_proveedor)
    WHERE id_proveedor = p_id_proveedor;
END$$

DROP PROCEDURE IF EXISTS `sp_proveedor_eliminar`$$
CREATE PROCEDURE `sp_proveedor_eliminar`(IN p_id_proveedor INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM proveedor WHERE id_proveedor = p_id_proveedor) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El proveedor no existe.';
    END IF;
    UPDATE proveedor SET activo = 0 WHERE id_proveedor = p_id_proveedor;
END$$

DROP PROCEDURE IF EXISTS `sp_proveedor_restaurar`$$
CREATE PROCEDURE `sp_proveedor_restaurar`(IN p_id_proveedor INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM proveedor WHERE id_proveedor = p_id_proveedor) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El proveedor no existe.';
    END IF;
    UPDATE proveedor SET activo = 1 WHERE id_proveedor = p_id_proveedor;
END$$

-- ============================================================================
-- 32. PRODUCTO (bandera lógica nativa: estado)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_producto_listar`$$
CREATE PROCEDURE `sp_producto_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        pr.id_producto,
        pr.nombre_producto,
        pr.descripcion,
        pr.tipo_medida,
        pr.precio_venta,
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
        pr.estado,
        pr.proveedor_id_proveedor,
        prov.nombre_proveedor,
        pr.categoria_producto_id_categoria_producto,
        cp.nombre_categoria,
        COALESCE(sa.cantidad_actual, 0) AS cantidad_actual,
        COALESCE(sa.stock_minimo, 0.00) AS stock_minimo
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
        nombre_producto, descripcion, tipo_medida, precio_venta, estado,
        proveedor_id_proveedor, categoria_producto_id_categoria_producto
    ) VALUES (
        TRIM(p_nombre_producto), NULLIF(TRIM(p_descripcion), ''), TRIM(p_tipo_medida),
        p_precio_venta, 1, p_id_proveedor, p_id_categoria_producto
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
    IN p_id_categoria_producto INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM producto WHERE id_producto = p_id_producto) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El producto no existe.';
    END IF;
    IF p_precio_venta IS NULL OR p_precio_venta < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio de venta debe ser mayor o igual a cero.';
    END IF;

    UPDATE producto
    SET nombre_producto = TRIM(p_nombre_producto),
        descripcion = NULLIF(TRIM(p_descripcion), ''),
        tipo_medida = TRIM(p_tipo_medida),
        precio_venta = p_precio_venta,
        proveedor_id_proveedor = p_id_proveedor,
        categoria_producto_id_categoria_producto = p_id_categoria_producto
    WHERE id_producto = p_id_producto;
END$$

DROP PROCEDURE IF EXISTS `sp_producto_eliminar`$$
CREATE PROCEDURE `sp_producto_eliminar`(IN p_id_producto INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM producto WHERE id_producto = p_id_producto) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El producto no existe.';
    END IF;
    UPDATE producto SET estado = 0 WHERE id_producto = p_id_producto;
END$$

DROP PROCEDURE IF EXISTS `sp_producto_restaurar`$$
CREATE PROCEDURE `sp_producto_restaurar`(IN p_id_producto INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM producto WHERE id_producto = p_id_producto) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El producto no existe.';
    END IF;
    UPDATE producto SET estado = 1 WHERE id_producto = p_id_producto;
END$$

-- ============================================================================
-- 33. STOCK_ALMACEN (bandera lógica: activo | UNIQUE uq_stock_producto)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_stock_almacen_listar`$$
CREATE PROCEDURE `sp_stock_almacen_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        sa.id_stock_almacen,
        sa.cantidad_actual,
        sa.fecha_actualizacion,
        sa.stock_minimo,
        sa.stock_maximo,
        sa.producto_id_producto,
        pr.nombre_producto,
        pr.tipo_medida,
        pr.precio_venta,
        sa.activo
    FROM stock_almacen sa
    INNER JOIN producto pr ON pr.id_producto = sa.producto_id_producto
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR (sa.activo = 1 AND pr.estado = 1)
    ORDER BY pr.nombre_producto ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_stock_almacen_bajo_minimo`$$
CREATE PROCEDURE `sp_stock_almacen_bajo_minimo`()
BEGIN
    SELECT
        sa.id_stock_almacen,
        sa.producto_id_producto,
        pr.nombre_producto,
        sa.cantidad_actual,
        sa.stock_minimo,
        sa.stock_maximo,
        sa.fecha_actualizacion
    FROM stock_almacen sa
    INNER JOIN producto pr ON pr.id_producto = sa.producto_id_producto
    WHERE sa.activo = 1
      AND pr.estado = 1
      AND sa.cantidad_actual <= sa.stock_minimo
    ORDER BY sa.cantidad_actual ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_stock_almacen_obtener_por_id`$$
CREATE PROCEDURE `sp_stock_almacen_obtener_por_id`(IN p_id_stock_almacen INT)
BEGIN
    SELECT
        sa.id_stock_almacen,
        sa.cantidad_actual,
        sa.fecha_actualizacion,
        sa.stock_minimo,
        sa.stock_maximo,
        sa.producto_id_producto,
        pr.nombre_producto,
        sa.activo
    FROM stock_almacen sa
    INNER JOIN producto pr ON pr.id_producto = sa.producto_id_producto
    WHERE sa.id_stock_almacen = p_id_stock_almacen;
END$$

DROP PROCEDURE IF EXISTS `sp_stock_almacen_insertar`$$
CREATE PROCEDURE `sp_stock_almacen_insertar`(
    IN p_cantidad_actual INT,
    IN p_stock_minimo DECIMAL(10,2),
    IN p_stock_maximo DECIMAL(10,2),
    IN p_id_producto INT,
    OUT p_id_generado INT
)
BEGIN
    DECLARE v_existente INT DEFAULT NULL;

    IF p_cantidad_actual IS NULL OR p_cantidad_actual < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad actual no puede ser negativa.';
    END IF;
    IF p_stock_minimo < 0 OR p_stock_maximo < p_stock_minimo THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El rango de stock mínimo y máximo es inválido.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM producto WHERE id_producto = p_id_producto AND estado = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El producto no existe o está inactivo.';
    END IF;

    SELECT id_stock_almacen INTO v_existente
    FROM stock_almacen
    WHERE producto_id_producto = p_id_producto
    LIMIT 1;

    IF v_existente IS NOT NULL THEN
        UPDATE stock_almacen
        SET cantidad_actual = p_cantidad_actual,
            stock_minimo = p_stock_minimo,
            stock_maximo = p_stock_maximo,
            fecha_actualizacion = NOW(),
            activo = 1
        WHERE id_stock_almacen = v_existente;
        SET p_id_generado = v_existente;
    ELSE
        INSERT INTO stock_almacen (
            cantidad_actual, fecha_actualizacion, stock_minimo, stock_maximo, producto_id_producto, activo
        ) VALUES (
            p_cantidad_actual, NOW(), p_stock_minimo, p_stock_maximo, p_id_producto, 1
        );
        SET p_id_generado = LAST_INSERT_ID();
    END IF;
END$$

DROP PROCEDURE IF EXISTS `sp_stock_almacen_actualizar`$$
CREATE PROCEDURE `sp_stock_almacen_actualizar`(
    IN p_id_stock_almacen INT,
    IN p_cantidad_actual INT,
    IN p_stock_minimo DECIMAL(10,2),
    IN p_stock_maximo DECIMAL(10,2)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM stock_almacen WHERE id_stock_almacen = p_id_stock_almacen) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de stock no existe.';
    END IF;
    IF p_cantidad_actual IS NULL OR p_cantidad_actual < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad actual no puede ser negativa.';
    END IF;
    IF p_stock_minimo < 0 OR p_stock_maximo < p_stock_minimo THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El rango de stock mínimo y máximo es inválido.';
    END IF;

    UPDATE stock_almacen
    SET cantidad_actual = p_cantidad_actual,
        stock_minimo = p_stock_minimo,
        stock_maximo = p_stock_maximo,
        fecha_actualizacion = NOW()
    WHERE id_stock_almacen = p_id_stock_almacen;
END$$

DROP PROCEDURE IF EXISTS `sp_stock_almacen_ajustar`$$
CREATE PROCEDURE `sp_stock_almacen_ajustar`(
    IN p_id_producto INT,
    IN p_delta INT
)
BEGIN
    DECLARE v_actual INT;

    SELECT cantidad_actual INTO v_actual
    FROM stock_almacen
    WHERE producto_id_producto = p_id_producto AND activo = 1
    LIMIT 1;

    IF v_actual IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No existe un registro de stock activo para ese producto.';
    END IF;
    IF (v_actual + p_delta) < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock insuficiente para realizar la operación.';
    END IF;

    UPDATE stock_almacen
    SET cantidad_actual = cantidad_actual + p_delta,
        fecha_actualizacion = NOW()
    WHERE producto_id_producto = p_id_producto;
END$$

DROP PROCEDURE IF EXISTS `sp_stock_almacen_eliminar`$$
CREATE PROCEDURE `sp_stock_almacen_eliminar`(IN p_id_stock_almacen INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM stock_almacen WHERE id_stock_almacen = p_id_stock_almacen) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de stock no existe.';
    END IF;
    UPDATE stock_almacen SET activo = 0 WHERE id_stock_almacen = p_id_stock_almacen;
END$$

DROP PROCEDURE IF EXISTS `sp_stock_almacen_restaurar`$$
CREATE PROCEDURE `sp_stock_almacen_restaurar`(IN p_id_stock_almacen INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM stock_almacen WHERE id_stock_almacen = p_id_stock_almacen) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de stock no existe.';
    END IF;
    UPDATE stock_almacen SET activo = 1 WHERE id_stock_almacen = p_id_stock_almacen;
END$$

-- ============================================================================
-- 34. FACTURA (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_factura_recalcular_totales`$$
CREATE PROCEDURE `sp_factura_recalcular_totales`(IN p_id_factura INT)
BEGIN
    DECLARE v_subtotal DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_descuento DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_impuesto DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_total DECIMAL(10,2) DEFAULT 0.00;

    IF NOT EXISTS (SELECT 1 FROM factura WHERE id_factura = p_id_factura) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La factura no existe.';
    END IF;

    SELECT
        COALESCE(SUM(subtotal_linea), 0.00),
        COALESCE(SUM(descuento), 0.00),
        COALESCE(SUM(impuesto), 0.00),
        COALESCE(SUM(total_linea), 0.00)
    INTO v_subtotal, v_descuento, v_impuesto, v_total
    FROM detalle_factura
    WHERE id_factura = p_id_factura
      AND activo = 1;

    UPDATE factura
    SET subtotal = v_subtotal,
        descuento = v_descuento,
        impuesto = v_impuesto,
        total = v_total
    WHERE id_factura = p_id_factura;
END$$

DROP PROCEDURE IF EXISTS `sp_factura_listar`$$
CREATE PROCEDURE `sp_factura_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        f.id_factura,
        f.fecha_emision,
        f.subtotal,
        f.impuesto,
        f.descuento,
        f.total,
        f.id_cliente,
        CONCAT(c.nombre, ' ', c.cliente_apellidos) AS nombre_cliente,
        f.id_consulta,
        f.id_estado_factura,
        ef.descripcion_estado AS estado_factura,
        f.id_metodo_pago,
        mp.nombre_metodo AS metodo_pago,
        f.activo
    FROM factura f
    INNER JOIN cliente c ON c.num_identidad_cliente = f.id_cliente
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    INNER JOIN metodo_pago mp ON mp.id_metodo_pago = f.id_metodo_pago
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR f.activo = 1
    ORDER BY f.fecha_emision DESC, f.id_factura DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_factura_listar_por_cliente`$$
CREATE PROCEDURE `sp_factura_listar_por_cliente`(
    IN p_id_cliente VARCHAR(13),
    IN p_incluir_inactivos TINYINT
)
BEGIN
    SELECT
        f.id_factura,
        f.fecha_emision,
        f.subtotal,
        f.impuesto,
        f.descuento,
        f.total,
        f.id_consulta,
        f.id_estado_factura,
        ef.descripcion_estado AS estado_factura,
        f.id_metodo_pago,
        mp.nombre_metodo AS metodo_pago,
        f.activo
    FROM factura f
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    INNER JOIN metodo_pago mp ON mp.id_metodo_pago = f.id_metodo_pago
    WHERE f.id_cliente = p_id_cliente
      AND (COALESCE(p_incluir_inactivos, 0) = 1 OR f.activo = 1)
    ORDER BY f.fecha_emision DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_factura_obtener_por_id`$$
CREATE PROCEDURE `sp_factura_obtener_por_id`(IN p_id_factura INT)
BEGIN
    SELECT
        f.id_factura,
        f.fecha_emision,
        f.subtotal,
        f.impuesto,
        f.descuento,
        f.total,
        f.id_cliente,
        CONCAT(c.nombre, ' ', c.cliente_apellidos) AS nombre_cliente,
        f.id_consulta,
        f.id_estado_factura,
        ef.descripcion_estado AS estado_factura,
        f.id_metodo_pago,
        mp.nombre_metodo AS metodo_pago,
        f.activo
    FROM factura f
    INNER JOIN cliente c ON c.num_identidad_cliente = f.id_cliente
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    INNER JOIN metodo_pago mp ON mp.id_metodo_pago = f.id_metodo_pago
    WHERE f.id_factura = p_id_factura;
END$$

DROP PROCEDURE IF EXISTS `sp_factura_insertar`$$
CREATE PROCEDURE `sp_factura_insertar`(
    IN p_subtotal DECIMAL(10,2),
    IN p_impuesto DECIMAL(10,2),
    IN p_descuento DECIMAL(10,2),
    IN p_total DECIMAL(10,2),
    IN p_id_cliente VARCHAR(13),
    IN p_id_consulta INT,
    IN p_id_estado_factura INT,
    IN p_id_metodo_pago INT,
    OUT p_id_generado INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cliente WHERE num_identidad_cliente = p_id_cliente AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cliente no existe o está inactivo.';
    END IF;
    IF p_id_consulta IS NOT NULL AND NOT EXISTS (SELECT 1 FROM consulta WHERE id_consulta = p_id_consulta) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La consulta asociada no existe.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM estado_factura WHERE id_estado_factura = p_id_estado_factura AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de factura no existe o está inactivo.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM metodo_pago WHERE id_metodo_pago = p_id_metodo_pago AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El método de pago no existe o está inactivo.';
    END IF;

    INSERT INTO factura (
        subtotal, impuesto, descuento, total,
        id_cliente, id_consulta, id_estado_factura, id_metodo_pago, activo
    ) VALUES (
        COALESCE(p_subtotal, 0.00), COALESCE(p_impuesto, 0.00),
        COALESCE(p_descuento, 0.00), COALESCE(p_total, 0.00),
        p_id_cliente, p_id_consulta, p_id_estado_factura, p_id_metodo_pago, 1
    );

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_factura_actualizar`$$
CREATE PROCEDURE `sp_factura_actualizar`(
    IN p_id_factura INT,
    IN p_id_estado_factura INT,
    IN p_id_metodo_pago INT,
    IN p_id_consulta INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM factura WHERE id_factura = p_id_factura) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La factura no existe.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM estado_factura WHERE id_estado_factura = p_id_estado_factura) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de factura no existe.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM metodo_pago WHERE id_metodo_pago = p_id_metodo_pago) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El método de pago no existe.';
    END IF;

    UPDATE factura
    SET id_estado_factura = p_id_estado_factura,
        id_metodo_pago = p_id_metodo_pago,
        id_consulta = p_id_consulta
    WHERE id_factura = p_id_factura;
END$$

DROP PROCEDURE IF EXISTS `sp_factura_eliminar`$$
CREATE PROCEDURE `sp_factura_eliminar`(IN p_id_factura INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM factura WHERE id_factura = p_id_factura) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La factura no existe.';
    END IF;
    UPDATE factura SET activo = 0 WHERE id_factura = p_id_factura;
END$$

DROP PROCEDURE IF EXISTS `sp_factura_restaurar`$$
CREATE PROCEDURE `sp_factura_restaurar`(IN p_id_factura INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM factura WHERE id_factura = p_id_factura) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La factura no existe.';
    END IF;
    UPDATE factura SET activo = 1 WHERE id_factura = p_id_factura;
END$$

-- ============================================================================
-- 35. DETALLE_FACTURA (bandera lógica: activo | columnas generadas respetadas)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_detalle_factura_listar`$$
CREATE PROCEDURE `sp_detalle_factura_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        df.id_detalle_factura,
        df.cantidad,
        df.precio_unitario,
        df.subtotal_linea,
        df.descuento,
        df.impuesto,
        df.total_linea,
        df.id_tipo_item,
        ti.item_descripcion,
        df.id_servicio,
        s.nombre_servicio,
        df.producto_id_producto,
        pr.nombre_producto,
        COALESCE(s.nombre_servicio, pr.nombre_producto) AS descripcion_item,
        df.id_factura,
        df.activo
    FROM detalle_factura df
    INNER JOIN tipo_item ti ON ti.id_tipo_item = df.id_tipo_item
    LEFT JOIN servicio s ON s.id_servicio = df.id_servicio
    LEFT JOIN producto pr ON pr.id_producto = df.producto_id_producto
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR df.activo = 1
    ORDER BY df.id_factura DESC, df.id_detalle_factura ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_detalle_factura_listar_por_factura`$$
CREATE PROCEDURE `sp_detalle_factura_listar_por_factura`(
    IN p_id_factura INT,
    IN p_incluir_inactivos TINYINT
)
BEGIN
    SELECT
        df.id_detalle_factura,
        df.cantidad,
        df.precio_unitario,
        df.subtotal_linea,
        df.descuento,
        df.impuesto,
        df.total_linea,
        df.id_tipo_item,
        ti.item_descripcion,
        df.id_servicio,
        s.nombre_servicio,
        df.producto_id_producto,
        pr.nombre_producto,
        COALESCE(s.nombre_servicio, pr.nombre_producto) AS descripcion_item,
        df.id_factura,
        df.activo
    FROM detalle_factura df
    INNER JOIN tipo_item ti ON ti.id_tipo_item = df.id_tipo_item
    LEFT JOIN servicio s ON s.id_servicio = df.id_servicio
    LEFT JOIN producto pr ON pr.id_producto = df.producto_id_producto
    WHERE df.id_factura = p_id_factura
      AND (COALESCE(p_incluir_inactivos, 0) = 1 OR df.activo = 1)
    ORDER BY df.id_detalle_factura ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_detalle_factura_obtener_por_id`$$
CREATE PROCEDURE `sp_detalle_factura_obtener_por_id`(IN p_id_detalle_factura INT)
BEGIN
    SELECT
        df.id_detalle_factura,
        df.cantidad,
        df.precio_unitario,
        df.subtotal_linea,
        df.descuento,
        df.impuesto,
        df.total_linea,
        df.id_tipo_item,
        df.id_servicio,
        df.producto_id_producto,
        df.id_factura,
        df.activo
    FROM detalle_factura df
    WHERE df.id_detalle_factura = p_id_detalle_factura;
END$$

DROP PROCEDURE IF EXISTS `sp_detalle_factura_insertar`$$
CREATE PROCEDURE `sp_detalle_factura_insertar`(
    IN p_cantidad DECIMAL(5,2),
    IN p_precio_unitario DECIMAL(10,2),
    IN p_descuento DECIMAL(10,2),
    IN p_impuesto DECIMAL(10,2),
    IN p_id_tipo_item INT,
    IN p_id_servicio INT,
    IN p_id_factura INT,
    IN p_id_producto INT,
    OUT p_id_generado INT
)
BEGIN
    IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad debe ser mayor que cero.';
    END IF;
    IF p_precio_unitario IS NULL OR p_precio_unitario < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio unitario no puede ser negativo.';
    END IF;
    -- Validar restricción chk_detalle_factura_un_tipo: exactamente uno entre servicio o producto
    IF (p_id_servicio IS NULL AND p_id_producto IS NULL)
       OR (p_id_servicio IS NOT NULL AND p_id_producto IS NOT NULL) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cada línea debe referenciar exactamente un servicio o un producto, nunca ambos ni ninguno.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM factura WHERE id_factura = p_id_factura AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La factura no existe o está inactiva.';
    END IF;

    -- No se insertan subtotal_linea ni total_linea porque son columnas GENERATED ALWAYS
    INSERT INTO detalle_factura (
        cantidad, precio_unitario, descuento, impuesto,
        id_tipo_item, id_servicio, id_factura, producto_id_producto, activo
    ) VALUES (
        p_cantidad, p_precio_unitario, COALESCE(p_descuento, 0.00), COALESCE(p_impuesto, 0.00),
        p_id_tipo_item, p_id_servicio, p_id_factura, p_id_producto, 1
    );

    SET p_id_generado = LAST_INSERT_ID();

    CALL sp_factura_recalcular_totales(p_id_factura);
END$$

DROP PROCEDURE IF EXISTS `sp_detalle_factura_actualizar`$$
CREATE PROCEDURE `sp_detalle_factura_actualizar`(
    IN p_id_detalle_factura INT,
    IN p_cantidad DECIMAL(5,2),
    IN p_precio_unitario DECIMAL(10,2),
    IN p_descuento DECIMAL(10,2),
    IN p_impuesto DECIMAL(10,2)
)
BEGIN
    DECLARE v_id_factura INT;

    SELECT id_factura INTO v_id_factura
    FROM detalle_factura
    WHERE id_detalle_factura = p_id_detalle_factura;

    IF v_id_factura IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El detalle de factura no existe.';
    END IF;
    IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad debe ser mayor que cero.';
    END IF;

    UPDATE detalle_factura
    SET cantidad = p_cantidad,
        precio_unitario = p_precio_unitario,
        descuento = COALESCE(p_descuento, 0.00),
        impuesto = COALESCE(p_impuesto, 0.00)
    WHERE id_detalle_factura = p_id_detalle_factura;

    CALL sp_factura_recalcular_totales(v_id_factura);
END$$

DROP PROCEDURE IF EXISTS `sp_detalle_factura_eliminar`$$
CREATE PROCEDURE `sp_detalle_factura_eliminar`(IN p_id_detalle_factura INT)
BEGIN
    DECLARE v_id_factura INT;

    SELECT id_factura INTO v_id_factura
    FROM detalle_factura
    WHERE id_detalle_factura = p_id_detalle_factura;

    IF v_id_factura IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El detalle de factura no existe.';
    END IF;

    UPDATE detalle_factura SET activo = 0 WHERE id_detalle_factura = p_id_detalle_factura;
    CALL sp_factura_recalcular_totales(v_id_factura);
END$$

DROP PROCEDURE IF EXISTS `sp_detalle_factura_restaurar`$$
CREATE PROCEDURE `sp_detalle_factura_restaurar`(IN p_id_detalle_factura INT)
BEGIN
    DECLARE v_id_factura INT;

    SELECT id_factura INTO v_id_factura
    FROM detalle_factura
    WHERE id_detalle_factura = p_id_detalle_factura;

    IF v_id_factura IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El detalle de factura no existe.';
    END IF;

    UPDATE detalle_factura SET activo = 1 WHERE id_detalle_factura = p_id_detalle_factura;
    CALL sp_factura_recalcular_totales(v_id_factura);
END$$

-- ============================================================================
-- 36. ANALÍTICA DEL DASHBOARD (Tarjetas KPI, Gráficos de Línea y Barras)
-- ============================================================================

-- Tarjetas KPI principales en una sola petición
DROP PROCEDURE IF EXISTS `sp_dashboard_kpis`$$
CREATE PROCEDURE `sp_dashboard_kpis`()
BEGIN
    SELECT
        (
            SELECT COALESCE(SUM(f.total), 0.00)
            FROM factura f
            INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
            WHERE f.activo = 1
              AND LOWER(ef.descripcion_estado) NOT LIKE '%anulad%'
              AND LOWER(ef.descripcion_estado) NOT LIKE '%cancel%'
        ) AS ingresos_totales,
        (
            SELECT COALESCE(SUM(f.total), 0.00)
            FROM factura f
            INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
            WHERE f.activo = 1
              AND LOWER(ef.descripcion_estado) NOT LIKE '%anulad%'
              AND LOWER(ef.descripcion_estado) NOT LIKE '%cancel%'
              AND YEAR(f.fecha_emision) = YEAR(CURDATE())
              AND MONTH(f.fecha_emision) = MONTH(CURDATE())
        ) AS ingresos_mes_actual,
        (
            SELECT COUNT(*)
            FROM factura f
            INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
            WHERE f.activo = 1
              AND LOWER(ef.descripcion_estado) NOT LIKE '%anulad%'
              AND LOWER(ef.descripcion_estado) NOT LIKE '%cancel%'
        ) AS facturas_emitidas,
        (
            SELECT COUNT(*)
            FROM cita
            WHERE activo = 1
        ) AS citas_totales,
        (
            SELECT COUNT(*)
            FROM cita
            WHERE activo = 1
              AND fecha_cita = CURDATE()
        ) AS citas_hoy,
        (
            SELECT COUNT(*)
            FROM cita c
            INNER JOIN estado_cita ec ON ec.id_estado_cita = c.id_estado_cita
            WHERE c.activo = 1
              AND ec.bloquea_horario = 1
              AND c.fecha_cita >= CURDATE()
        ) AS citas_pendientes,
        (
            SELECT COUNT(*)
            FROM paciente
            WHERE activo = 1
        ) AS pacientes_activos,
        (
            SELECT COUNT(*)
            FROM cliente
            WHERE activo = 1
        ) AS clientes_activos,
        (
            SELECT COUNT(*)
            FROM producto
            WHERE estado = 1
        ) AS productos_activos,
        (
            SELECT COUNT(*)
            FROM stock_almacen sa
            INNER JOIN producto pr ON pr.id_producto = sa.producto_id_producto
            WHERE sa.activo = 1
              AND pr.estado = 1
              AND sa.cantidad_actual <= sa.stock_minimo
        ) AS productos_stock_bajo;
END$$

-- Gráfico de Línea: Tendencia de ingresos mensuales (últimos N meses)
DROP PROCEDURE IF EXISTS `sp_dashboard_ingresos_mensuales`$$
CREATE PROCEDURE `sp_dashboard_ingresos_mensuales`(IN p_meses INT)
BEGIN
    DECLARE v_meses INT;
    SET v_meses = GREATEST(1, COALESCE(p_meses, 6));

    SELECT
        DATE_FORMAT(f.fecha_emision, '%Y-%m') AS anio_mes,
        DATE_FORMAT(f.fecha_emision, '%b %Y') AS etiqueta_mes,
        COALESCE(SUM(f.total), 0.00) AS total_ingresos,
        COUNT(f.id_factura) AS cantidad_facturas
    FROM factura f
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    WHERE f.activo = 1
      AND LOWER(ef.descripcion_estado) NOT LIKE '%anulad%'
      AND LOWER(ef.descripcion_estado) NOT LIKE '%cancel%'
      AND f.fecha_emision >= DATE_SUB(DATE_FORMAT(CURDATE(), '%Y-%m-01'), INTERVAL (v_meses - 1) MONTH)
    GROUP BY DATE_FORMAT(f.fecha_emision, '%Y-%m'), DATE_FORMAT(f.fecha_emision, '%b %Y')
    ORDER BY anio_mes ASC;
END$$

-- Gráfico de Línea: Tendencia mensual de citas registradas (últimos N meses)
DROP PROCEDURE IF EXISTS `sp_dashboard_citas_mensuales`$$
CREATE PROCEDURE `sp_dashboard_citas_mensuales`(IN p_meses INT)
BEGIN
    DECLARE v_meses INT;
    SET v_meses = GREATEST(1, COALESCE(p_meses, 6));

    SELECT
        DATE_FORMAT(c.fecha_cita, '%Y-%m') AS anio_mes,
        DATE_FORMAT(c.fecha_cita, '%b %Y') AS etiqueta_mes,
        COUNT(c.id_cita) AS total_citas
    FROM cita c
    WHERE c.activo = 1
      AND c.fecha_cita >= DATE_SUB(DATE_FORMAT(CURDATE(), '%Y-%m-01'), INTERVAL (v_meses - 1) MONTH)
    GROUP BY DATE_FORMAT(c.fecha_cita, '%Y-%m'), DATE_FORMAT(c.fecha_cita, '%b %Y')
    ORDER BY anio_mes ASC;
END$$

-- Gráfico de Barras / Distribución: Citas agrupadas por estado
DROP PROCEDURE IF EXISTS `sp_dashboard_citas_por_estado`$$
CREATE PROCEDURE `sp_dashboard_citas_por_estado`()
BEGIN
    SELECT
        ec.id_estado_cita,
        ec.nombre_estado,
        COUNT(c.id_cita) AS total_citas
    FROM estado_cita ec
    LEFT JOIN cita c ON c.id_estado_cita = ec.id_estado_cita AND c.activo = 1
    WHERE ec.activo = 1
    GROUP BY ec.id_estado_cita, ec.nombre_estado
    ORDER BY total_citas DESC, ec.nombre_estado ASC;
END$$

-- Gráfico de Barras: Pacientes activos agrupados por especie
DROP PROCEDURE IF EXISTS `sp_dashboard_pacientes_por_especie`$$
CREATE PROCEDURE `sp_dashboard_pacientes_por_especie`()
BEGIN
    SELECT
        e.id_especie,
        e.nombre_especie,
        COUNT(p.codigo_paciente) AS total_pacientes
    FROM especie e
    LEFT JOIN raza r ON r.id_especie = e.id_especie AND r.activo = 1
    LEFT JOIN paciente p ON p.id_raza = r.id_raza AND p.activo = 1
    WHERE e.activo = 1
    GROUP BY e.id_especie, e.nombre_especie
    ORDER BY total_pacientes DESC, e.nombre_especie ASC;
END$$

-- Gráfico de Barras: Top servicios más facturados
DROP PROCEDURE IF EXISTS `sp_dashboard_top_servicios`$$
CREATE PROCEDURE `sp_dashboard_top_servicios`(IN p_limite INT)
BEGIN
    DECLARE v_limite INT;
    SET v_limite = GREATEST(1, COALESCE(p_limite, 6));

    SELECT
        s.id_servicio,
        s.nombre_servicio,
        COALESCE(SUM(df.cantidad), 0) AS cantidad_vendida,
        COALESCE(SUM(df.total_linea), 0.00) AS total_facturado
    FROM servicio s
    INNER JOIN detalle_factura df ON df.id_servicio = s.id_servicio AND df.activo = 1
    INNER JOIN factura f ON f.id_factura = df.id_factura AND f.activo = 1
    WHERE s.estado = 1
    GROUP BY s.id_servicio, s.nombre_servicio
    ORDER BY total_facturado DESC, cantidad_vendida DESC
    LIMIT v_limite;
END$$

DELIMITER ;
