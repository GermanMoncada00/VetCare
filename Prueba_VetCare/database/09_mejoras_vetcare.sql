-- ============================================================================
-- VetCare - 09: Migración Idempotente de Mejoras del Sistema
--   1. Ampliación de raza.nombre_raza a VARCHAR(60)
--   2. sp_usuario_autenticar con id_veterinario dinámico
--   3. Filtrado de citas por veterinario (sp_cita_listar_por_veterinario)
--   4. sp_factura_listar con columna tipo_servicio
--   5. Orden predeterminado ascendente (1, 2, 3...) en catálogos y listados
--   6. Módulo completo de Cierre de Caja (tablas + procedimientos almacenados)
-- Motor: MySQL 8.0+ | Esquema: vetcare
-- ============================================================================

USE `vetcare`;

-- ----------------------------------------------------------------------------
-- 1. Ampliar raza.nombre_raza de VARCHAR(30) a VARCHAR(60) sin perder datos
-- ----------------------------------------------------------------------------
ALTER TABLE `raza`
    MODIFY COLUMN `nombre_raza` VARCHAR(60) NOT NULL;

-- ----------------------------------------------------------------------------
-- 2. Tablas del módulo de Cierre de Caja
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cierre_caja` (
    `id_cierre` INT NOT NULL AUTO_INCREMENT,
    `fecha_apertura` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `fecha_cierre` DATETIME NULL DEFAULT NULL,
    `id_usuario` INT UNSIGNED NOT NULL,
    `saldo_inicial` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `total_facturas` INT NOT NULL DEFAULT 0,
    `facturas_pagadas` INT NOT NULL DEFAULT 0,
    `facturas_pendientes` INT NOT NULL DEFAULT 0,
    `facturas_anuladas` INT NOT NULL DEFAULT 0,
    `total_ingresos` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `ingresos_efectivo` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `ingresos_tarjeta` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `ingresos_transferencia` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `ingresos_otros` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `entradas_efectivo` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `salidas_efectivo` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `efectivo_esperado` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `efectivo_contado` DECIMAL(10,2) NULL DEFAULT NULL,
    `diferencia` DECIMAL(10,2) NULL DEFAULT NULL,
    `observaciones` TEXT NULL,
    `estado_caja` ENUM('ABIERTA', 'CERRADA') NOT NULL DEFAULT 'ABIERTA',
    `activo` TINYINT NOT NULL DEFAULT 1,
    PRIMARY KEY (`id_cierre`),
    INDEX `idx_cierre_caja_usuario` (`id_usuario` ASC),
    INDEX `idx_cierre_caja_estado` (`estado_caja` ASC),
    INDEX `idx_cierre_caja_apertura` (`fecha_apertura` ASC),
    CONSTRAINT `fk_cierre_caja_usuario`
        FOREIGN KEY (`id_usuario`)
        REFERENCES `usuario` (`id_usuario`)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION
) ENGINE = InnoDB;

CREATE TABLE IF NOT EXISTS `movimiento_caja` (
    `id_movimiento` INT NOT NULL AUTO_INCREMENT,
    `id_cierre` INT NOT NULL,
    `tipo_movimiento` ENUM('ENTRADA', 'SALIDA') NOT NULL,
    `monto` DECIMAL(10,2) NOT NULL,
    `motivo` VARCHAR(200) NOT NULL,
    `fecha_movimiento` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `id_usuario` INT UNSIGNED NOT NULL,
    `activo` TINYINT NOT NULL DEFAULT 1,
    PRIMARY KEY (`id_movimiento`),
    INDEX `idx_movimiento_caja_cierre` (`id_cierre` ASC),
    CONSTRAINT `fk_movimiento_caja_cierre`
        FOREIGN KEY (`id_cierre`)
        REFERENCES `cierre_caja` (`id_cierre`)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,
    CONSTRAINT `fk_movimiento_caja_usuario`
        FOREIGN KEY (`id_usuario`)
        REFERENCES `usuario` (`id_usuario`)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION
) ENGINE = InnoDB;

CREATE TABLE IF NOT EXISTS `correccion_cierre_caja` (
    `id_correccion` INT NOT NULL AUTO_INCREMENT,
    `id_cierre` INT NOT NULL,
    `id_usuario_admin` INT UNSIGNED NOT NULL,
    `efectivo_contado_anterior` DECIMAL(10,2) NOT NULL,
    `efectivo_contado_nuevo` DECIMAL(10,2) NOT NULL,
    `diferencia_nueva` DECIMAL(10,2) NOT NULL,
    `motivo_correccion` VARCHAR(255) NOT NULL,
    `fecha_correccion` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id_correccion`),
    INDEX `idx_correccion_cierre` (`id_cierre` ASC),
    CONSTRAINT `fk_correccion_cierre`
        FOREIGN KEY (`id_cierre`)
        REFERENCES `cierre_caja` (`id_cierre`)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,
    CONSTRAINT `fk_correccion_admin`
        FOREIGN KEY (`id_usuario_admin`)
        REFERENCES `usuario` (`id_usuario`)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION
) ENGINE = InnoDB;

DELIMITER $$

-- ----------------------------------------------------------------------------
-- 3. Autenticación con id_veterinario dinámico
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_usuario_autenticar`$$
CREATE PROCEDURE `sp_usuario_autenticar`(IN p_nombre_usuario VARCHAR(50))
BEGIN
    SELECT
        u.id_usuario,
        u.nombre_usuario,
        u.`contraseña_hash` AS contrasena_hash,
        u.activo,
        u.num_identidad_empleado,
        CONCAT(e.nombre_empleado, ' ', e.apellido_empleado) AS nombre_completo,
        e.correo_electronico_empleado,
        u.id_rol,
        r.nombre AS nombre_rol,
        v.id_veterinario
    FROM usuario u
    INNER JOIN empleado e ON e.num_identidad_empleado = u.num_identidad_empleado
    INNER JOIN rol r ON r.id_rol = u.id_rol
    LEFT JOIN veterinario v ON v.num_identidad_empleado = u.num_identidad_empleado AND v.estado = 1
    WHERE u.nombre_usuario = TRIM(p_nombre_usuario)
      AND u.activo = 1
      AND e.estado = 1
      AND r.activo = 1
    LIMIT 1;
END$$

-- ----------------------------------------------------------------------------
-- 4. Procedimientos de Citas (orden cronológico ASC + filtro por veterinario)
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_cita_listar`$$
CREATE PROCEDURE `sp_cita_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        ci.id_cita,
        ci.fecha_cita,
        ci.hora_cita,
        ci.motivo,
        ci.fecha_registro,
        ci.observaciones,
        ci.activo,
        ci.codigo_paciente,
        p.nombre AS nombre_paciente,
        p.id_cliente,
        CONCAT(cl.nombre, ' ', cl.cliente_apellidos) AS nombre_cliente,
        ci.id_veterinario,
        CONCAT(emp.nombre_empleado, ' ', emp.apellido_empleado) AS nombre_veterinario,
        ci.id_estado_cita,
        ec.nombre_estado AS estado_cita,
        ec.bloquea_horario,
        ci.id_usuario,
        u.nombre_usuario
    FROM cita ci
    INNER JOIN paciente p ON p.codigo_paciente = ci.codigo_paciente
    INNER JOIN cliente cl ON cl.num_identidad_cliente = p.id_cliente
    INNER JOIN veterinario v ON v.id_veterinario = ci.id_veterinario
    INNER JOIN empleado emp ON emp.num_identidad_empleado = v.num_identidad_empleado
    INNER JOIN estado_cita ec ON ec.id_estado_cita = ci.id_estado_cita
    INNER JOIN usuario u ON u.id_usuario = ci.id_usuario
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR ci.activo = 1
    ORDER BY ci.fecha_cita ASC, ci.hora_cita ASC, ci.id_cita ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_cita_listar_por_veterinario`$$
CREATE PROCEDURE `sp_cita_listar_por_veterinario`(
    IN p_id_veterinario INT,
    IN p_incluir_inactivos TINYINT
)
BEGIN
    SELECT
        ci.id_cita,
        ci.fecha_cita,
        ci.hora_cita,
        ci.motivo,
        ci.fecha_registro,
        ci.observaciones,
        ci.activo,
        ci.codigo_paciente,
        p.nombre AS nombre_paciente,
        p.id_cliente,
        CONCAT(cl.nombre, ' ', cl.cliente_apellidos) AS nombre_cliente,
        ci.id_veterinario,
        CONCAT(emp.nombre_empleado, ' ', emp.apellido_empleado) AS nombre_veterinario,
        ci.id_estado_cita,
        ec.nombre_estado AS estado_cita,
        ec.bloquea_horario,
        ci.id_usuario,
        u.nombre_usuario
    FROM cita ci
    INNER JOIN paciente p ON p.codigo_paciente = ci.codigo_paciente
    INNER JOIN cliente cl ON cl.num_identidad_cliente = p.id_cliente
    INNER JOIN veterinario v ON v.id_veterinario = ci.id_veterinario
    INNER JOIN empleado emp ON emp.num_identidad_empleado = v.num_identidad_empleado
    INNER JOIN estado_cita ec ON ec.id_estado_cita = ci.id_estado_cita
    INNER JOIN usuario u ON u.id_usuario = ci.id_usuario
    WHERE ci.id_veterinario = p_id_veterinario
      AND (COALESCE(p_incluir_inactivos, 0) = 1 OR ci.activo = 1)
    ORDER BY ci.fecha_cita ASC, ci.hora_cita ASC, ci.id_cita ASC;
END$$

-- ----------------------------------------------------------------------------
-- 5. Procedimiento sp_factura_listar con tipo_servicio y orden ASC (1, 2, 3...)
-- ----------------------------------------------------------------------------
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
        COALESCE((
            SELECT GROUP_CONCAT(
                DISTINCT COALESCE(s.nombre_servicio, ti.item_descripcion)
                ORDER BY df.id_detalle_factura ASC
                SEPARATOR ', '
            )
            FROM detalle_factura df
            INNER JOIN tipo_item ti ON ti.id_tipo_item = df.id_tipo_item
            LEFT JOIN servicio s ON s.id_servicio = df.id_servicio
            WHERE df.id_factura = f.id_factura AND df.activo = 1
        ), 'Sin ítems') AS tipo_servicio,
        f.activo
    FROM factura f
    INNER JOIN cliente c ON c.num_identidad_cliente = f.id_cliente
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    INNER JOIN metodo_pago mp ON mp.id_metodo_pago = f.id_metodo_pago
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR f.activo = 1
    ORDER BY f.id_factura ASC;
END$$

-- ----------------------------------------------------------------------------
-- 6. Orden predeterminado ascendente (1, 2, 3, 4...) en listados y catálogos
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_rol_listar`$$
CREATE PROCEDURE `sp_rol_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_rol, nombre, descripcion_rol, activo
    FROM rol
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_rol ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_tipo_empleado_listar`$$
CREATE PROCEDURE `sp_tipo_empleado_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_tipo_empleado, nombre_tipo_empleado, activo
    FROM tipo_empleado
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_tipo_empleado ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_especialidad_listar`$$
CREATE PROCEDURE `sp_especialidad_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_especialidad, nombre_especialidad, descripcion_especialidad, activo
    FROM especialidad
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_especialidad ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_especie_listar`$$
CREATE PROCEDURE `sp_especie_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_especie, nombre_especie, activo
    FROM especie
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_especie ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_raza_listar`$$
CREATE PROCEDURE `sp_raza_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT r.id_raza, r.nombre_raza, r.id_especie, e.nombre_especie, r.activo
    FROM raza r
    INNER JOIN especie e ON e.id_especie = r.id_especie
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR r.activo = 1
    ORDER BY e.id_especie ASC, r.nombre_raza ASC, r.id_raza ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_raza_insertar`$$
CREATE PROCEDURE `sp_raza_insertar`(
    IN p_nombre_raza VARCHAR(60),
    IN p_id_especie INT,
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_raza, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la raza o variedad es obligatorio.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM especie WHERE id_especie = p_id_especie AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La especie seleccionada no existe o está inactiva.';
    END IF;
    IF EXISTS (SELECT 1 FROM raza WHERE LOWER(nombre_raza) = LOWER(TRIM(p_nombre_raza)) AND id_especie = p_id_especie) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe esa raza o variedad registrada para la especie seleccionada.';
    END IF;

    INSERT INTO raza (nombre_raza, id_especie, activo)
    VALUES (TRIM(p_nombre_raza), p_id_especie, 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_raza_actualizar`$$
CREATE PROCEDURE `sp_raza_actualizar`(
    IN p_id_raza INT,
    IN p_nombre_raza VARCHAR(60),
    IN p_id_especie INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM raza WHERE id_raza = p_id_raza) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La raza o variedad no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_raza, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la raza o variedad es obligatorio.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM especie WHERE id_especie = p_id_especie) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La especie seleccionada no existe.';
    END IF;
    IF EXISTS (SELECT 1 FROM raza WHERE LOWER(nombre_raza) = LOWER(TRIM(p_nombre_raza)) AND id_especie = p_id_especie AND id_raza <> p_id_raza) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otra raza o variedad con ese nombre en la misma especie.';
    END IF;

    UPDATE raza
    SET nombre_raza = TRIM(p_nombre_raza),
        id_especie = p_id_especie
    WHERE id_raza = p_id_raza;
END$$

DROP PROCEDURE IF EXISTS `sp_sexo_listar`$$
CREATE PROCEDURE `sp_sexo_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_sexo, nombre_sexo, activo
    FROM sexo
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_sexo ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_color_listar`$$
CREATE PROCEDURE `sp_color_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_color, nombre_color, activo
    FROM color
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_color ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_esterilizacion_listar`$$
CREATE PROCEDURE `sp_estado_esterilizacion_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_estado_esterilizacion, nombre_estado_esterilizacion, activo
    FROM estado_esterilizacion
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_estado_esterilizacion ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_paciente_listar`$$
CREATE PROCEDURE `sp_estado_paciente_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_estado_paciente, nombre_estado_paciente, activo
    FROM estado_paciente
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_estado_paciente ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_cita_listar`$$
CREATE PROCEDURE `sp_estado_cita_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_estado_cita, nombre_estado, bloquea_horario, activo
    FROM estado_cita
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_estado_cita ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_metodo_pago_listar`$$
CREATE PROCEDURE `sp_metodo_pago_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_metodo_pago, nombre_metodo, activo
    FROM metodo_pago
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_metodo_pago ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_factura_listar`$$
CREATE PROCEDURE `sp_estado_factura_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_estado_factura, descripcion_estado, activo
    FROM estado_factura
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_estado_factura ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_tipo_item_listar`$$
CREATE PROCEDURE `sp_tipo_item_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_tipo_item, item_descripcion, activo
    FROM tipo_item
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_tipo_item ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_categoria_producto_listar`$$
CREATE PROCEDURE `sp_categoria_producto_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_categoria_producto, nombre_categoria, descripcion, estado
    FROM categoria_producto
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR estado = 1
    ORDER BY id_categoria_producto ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_proveedor_listar`$$
CREATE PROCEDURE `sp_proveedor_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_proveedor, nombre_proveedor, numero_proveedor, activo
    FROM proveedor
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_proveedor ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_vacuna_listar`$$
CREATE PROCEDURE `sp_vacuna_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_vacuna, nombre_vacuna, descripcion, activo
    FROM vacuna
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_vacuna ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_empleado_listar`$$
CREATE PROCEDURE `sp_empleado_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        e.num_identidad_empleado,
        e.nombre_empleado,
        e.apellido_empleado,
        CONCAT(e.nombre_empleado, ' ', e.apellido_empleado) AS nombre_completo,
        e.telefono_empleado,
        e.correo_electronico_empleado,
        e.estado,
        e.fecha_registro,
        e.id_tipo_empleado,
        te.nombre_tipo_empleado
    FROM empleado e
    INNER JOIN tipo_empleado te ON te.id_tipo_empleado = e.id_tipo_empleado
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR e.estado = 1
    ORDER BY e.fecha_registro ASC, e.num_identidad_empleado ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_veterinario_listar`$$
CREATE PROCEDURE `sp_veterinario_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        v.id_veterinario,
        v.codigo_colegiado,
        v.estado,
        v.num_identidad_empleado,
        CONCAT(e.nombre_empleado, ' ', e.apellido_empleado) AS nombre_veterinario,
        e.telefono_empleado,
        e.correo_electronico_empleado,
        v.id_especialidad,
        esp.nombre_especialidad
    FROM veterinario v
    INNER JOIN empleado e ON e.num_identidad_empleado = v.num_identidad_empleado
    INNER JOIN especialidad esp ON esp.id_especialidad = v.id_especialidad
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR (v.estado = 1 AND e.estado = 1)
    ORDER BY v.id_veterinario ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_usuario_listar`$$
CREATE PROCEDURE `sp_usuario_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        u.id_usuario,
        u.nombre_usuario,
        u.activo,
        u.fecha_registro,
        u.num_identidad_empleado,
        CONCAT(e.nombre_empleado, ' ', e.apellido_empleado) AS nombre_empleado,
        u.id_rol,
        r.nombre AS nombre_rol
    FROM usuario u
    INNER JOIN empleado e ON e.num_identidad_empleado = u.num_identidad_empleado
    INNER JOIN rol r ON r.id_rol = u.id_rol
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR u.activo = 1
    ORDER BY u.id_usuario ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_cliente_listar`$$
CREATE PROCEDURE `sp_cliente_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        num_identidad_cliente,
        nombre,
        cliente_apellidos,
        CONCAT(nombre, ' ', cliente_apellidos) AS nombre_completo,
        telefono,
        correo_electronico,
        direccion,
        fecha_registro,
        activo
    FROM cliente
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY fecha_registro ASC, num_identidad_cliente ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_paciente_listar`$$
CREATE PROCEDURE `sp_paciente_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        p.codigo_paciente,
        p.nombre,
        p.apellido,
        p.fecha_nacimiento,
        p.peso_kg,
        p.nacimiento_estimado,
        p.descripcion,
        p.fecha_registro,
        p.activo,
        p.id_cliente,
        CONCAT(c.nombre, ' ', c.cliente_apellidos) AS nombre_cliente,
        r.id_especie,
        esp.nombre_especie,
        p.id_raza,
        r.nombre_raza,
        p.id_sexo,
        s.nombre_sexo,
        p.id_color,
        col.nombre_color,
        p.id_estado_esterilizacion,
        ee.nombre_estado_esterilizacion,
        p.id_estado_paciente,
        ep.nombre_estado_paciente
    FROM paciente p
    INNER JOIN cliente c ON c.num_identidad_cliente = p.id_cliente
    INNER JOIN raza r ON r.id_raza = p.id_raza
    INNER JOIN especie esp ON esp.id_especie = r.id_especie
    INNER JOIN sexo s ON s.id_sexo = p.id_sexo
    INNER JOIN color col ON col.id_color = p.id_color
    INNER JOIN estado_esterilizacion ee ON ee.id_estado_esterilizacion = p.id_estado_esterilizacion
    INNER JOIN estado_paciente ep ON ep.id_estado_paciente = p.id_estado_paciente
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR p.activo = 1
    ORDER BY p.codigo_paciente ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_servicio_listar`$$
CREATE PROCEDURE `sp_servicio_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_servicio, nombre_servicio, descripcion, precio, estado
    FROM servicio
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR estado = 1
    ORDER BY id_servicio ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_consulta_listar`$$
CREATE PROCEDURE `sp_consulta_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        co.id_consulta,
        co.fecha_consulta,
        co.peso_actual,
        co.temperatura,
        co.sintomas,
        co.observaciones,
        co.id_cita,
        co.id_paciente,
        p.nombre AS nombre_paciente,
        CONCAT(cl.nombre, ' ', cl.cliente_apellidos) AS nombre_cliente,
        co.activo
    FROM consulta co
    INNER JOIN paciente p ON p.codigo_paciente = co.id_paciente
    INNER JOIN cliente cl ON cl.num_identidad_cliente = p.id_cliente
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR co.activo = 1
    ORDER BY co.id_consulta ASC;
END$$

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
    ORDER BY pr.id_producto ASC;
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
    ORDER BY pr.id_producto ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_medicamento_listar`$$
CREATE PROCEDURE `sp_medicamento_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        id_medicamento, nombre_medicamento, presentacion, descripcion,
        fecha_fabricacion, fecha_vencimiento, ruta_imagen, activo
    FROM medicamento
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_medicamento ASC;
END$$

-- ----------------------------------------------------------------------------
-- 7. Procedimientos Almacenados del Módulo de CIERRE DE CAJA
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_cierre_caja_abrir`$$
CREATE PROCEDURE `sp_cierre_caja_abrir`(
    IN p_id_usuario INT UNSIGNED,
    IN p_saldo_inicial DECIMAL(10,2),
    IN p_observaciones TEXT,
    OUT p_id_generado INT
)
BEGIN
    IF p_saldo_inicial IS NULL OR p_saldo_inicial < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El saldo inicial de caja debe ser mayor o igual a cero.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM usuario WHERE id_usuario = p_id_usuario AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario responsable no existe o está inactivo.';
    END IF;
    IF EXISTS (SELECT 1 FROM cierre_caja WHERE estado_caja = 'ABIERTA' AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe una caja abierta. Cierre la jornada actual antes de abrir una nueva.';
    END IF;

    INSERT INTO cierre_caja (
        fecha_apertura, id_usuario, saldo_inicial, efectivo_esperado,
        observaciones, estado_caja, activo
    ) VALUES (
        NOW(), p_id_usuario, p_saldo_inicial, p_saldo_inicial,
        NULLIF(TRIM(p_observaciones), ''), 'ABIERTA', 1
    );

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_cierre_caja_calcular_resumen`$$
CREATE PROCEDURE `sp_cierre_caja_calcular_resumen`(IN p_id_cierre INT)
BEGIN
    DECLARE v_apertura DATETIME;
    DECLARE v_cierre DATETIME;
    DECLARE v_saldo_inicial DECIMAL(10,2);
    DECLARE v_estado VARCHAR(10);

    SELECT fecha_apertura, fecha_cierre, saldo_inicial, estado_caja
    INTO v_apertura, v_cierre, v_saldo_inicial, v_estado
    FROM cierre_caja
    WHERE id_cierre = p_id_cierre AND activo = 1;

    IF v_apertura IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cierre de caja especificado no existe.';
    END IF;

    -- Si la caja ya está CERRADA devuelve los montos congelados; si está ABIERTA calcula en tiempo real
    IF v_estado = 'CERRADA' THEN
        SELECT
            cc.id_cierre, cc.fecha_apertura, cc.fecha_cierre,
            cc.id_usuario, u.nombre_usuario,
            CONCAT(e.nombre_empleado, ' ', e.apellido_empleado) AS nombre_responsable,
            cc.saldo_inicial, cc.total_facturas, cc.facturas_pagadas,
            cc.facturas_pendientes, cc.facturas_anuladas,
            cc.total_ingresos, cc.ingresos_efectivo, cc.ingresos_tarjeta,
            cc.ingresos_transferencia, cc.ingresos_otros,
            cc.entradas_efectivo, cc.salidas_efectivo,
            cc.efectivo_esperado, cc.efectivo_contado, cc.diferencia,
            cc.observaciones, cc.estado_caja
        FROM cierre_caja cc
        INNER JOIN usuario u ON u.id_usuario = cc.id_usuario
        INNER JOIN empleado e ON e.num_identidad_empleado = u.num_identidad_empleado
        WHERE cc.id_cierre = p_id_cierre;
    ELSE
        SELECT
            cc.id_cierre,
            cc.fecha_apertura,
            cc.fecha_cierre,
            cc.id_usuario,
            u.nombre_usuario,
            CONCAT(e.nombre_empleado, ' ', e.apellido_empleado) AS nombre_responsable,
            cc.saldo_inicial,
            COALESCE(fac.total_facturas, 0) AS total_facturas,
            COALESCE(fac.facturas_pagadas, 0) AS facturas_pagadas,
            COALESCE(fac.facturas_pendientes, 0) AS facturas_pendientes,
            COALESCE(fac.facturas_anuladas, 0) AS facturas_anuladas,
            COALESCE(fac.total_ingresos, 0.00) AS total_ingresos,
            COALESCE(fac.ingresos_efectivo, 0.00) AS ingresos_efectivo,
            COALESCE(fac.ingresos_tarjeta, 0.00) AS ingresos_tarjeta,
            COALESCE(fac.ingresos_transferencia, 0.00) AS ingresos_transferencia,
            COALESCE(fac.ingresos_otros, 0.00) AS ingresos_otros,
            COALESCE(mov.entradas_efectivo, 0.00) AS entradas_efectivo,
            COALESCE(mov.salidas_efectivo, 0.00) AS salidas_efectivo,
            (cc.saldo_inicial + COALESCE(fac.ingresos_efectivo, 0.00)
                + COALESCE(mov.entradas_efectivo, 0.00)
                - COALESCE(mov.salidas_efectivo, 0.00)) AS efectivo_esperado,
            cc.efectivo_contado,
            cc.diferencia,
            cc.observaciones,
            cc.estado_caja
        FROM cierre_caja cc
        INNER JOIN usuario u ON u.id_usuario = cc.id_usuario
        INNER JOIN empleado e ON e.num_identidad_empleado = u.num_identidad_empleado
        LEFT JOIN (
            SELECT
                COUNT(*) AS total_facturas,
                SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%pagad%' THEN 1 ELSE 0 END) AS facturas_pagadas,
                SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%pendient%' THEN 1 ELSE 0 END) AS facturas_pendientes,
                SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%anulad%' OR LOWER(ef.descripcion_estado) LIKE '%cancel%' THEN 1 ELSE 0 END) AS facturas_anuladas,
                SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%pagad%' THEN f.total ELSE 0.00 END) AS total_ingresos,
                SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%pagad%' AND LOWER(mp.nombre_metodo) LIKE '%efectivo%' THEN f.total ELSE 0.00 END) AS ingresos_efectivo,
                SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%pagad%' AND LOWER(mp.nombre_metodo) LIKE '%tarjeta%' THEN f.total ELSE 0.00 END) AS ingresos_tarjeta,
                SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%pagad%' AND LOWER(mp.nombre_metodo) LIKE '%transfer%' THEN f.total ELSE 0.00 END) AS ingresos_transferencia,
                SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%pagad%'
                              AND LOWER(mp.nombre_metodo) NOT LIKE '%efectivo%'
                              AND LOWER(mp.nombre_metodo) NOT LIKE '%tarjeta%'
                              AND LOWER(mp.nombre_metodo) NOT LIKE '%transfer%'
                         THEN f.total ELSE 0.00 END) AS ingresos_otros
            FROM factura f
            INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
            INNER JOIN metodo_pago mp ON mp.id_metodo_pago = f.id_metodo_pago
            WHERE f.activo = 1
              AND f.fecha_emision >= v_apertura
              AND f.fecha_emision <= NOW()
        ) fac ON 1 = 1
        LEFT JOIN (
            SELECT
                SUM(CASE WHEN tipo_movimiento = 'ENTRADA' THEN monto ELSE 0.00 END) AS entradas_efectivo,
                SUM(CASE WHEN tipo_movimiento = 'SALIDA' THEN monto ELSE 0.00 END) AS salidas_efectivo
            FROM movimiento_caja
            WHERE id_cierre = p_id_cierre AND activo = 1
        ) mov ON 1 = 1
        WHERE cc.id_cierre = p_id_cierre;
    END IF;
END$$

DROP PROCEDURE IF EXISTS `sp_cierre_caja_obtener_abierto`$$
CREATE PROCEDURE `sp_cierre_caja_obtener_abierto`()
BEGIN
    DECLARE v_id_abierto INT DEFAULT NULL;

    SELECT id_cierre INTO v_id_abierto
    FROM cierre_caja
    WHERE estado_caja = 'ABIERTA' AND activo = 1
    ORDER BY id_cierre DESC
    LIMIT 1;

    IF v_id_abierto IS NOT NULL THEN
        CALL sp_cierre_caja_calcular_resumen(v_id_abierto);
    END IF;
END$$

DROP PROCEDURE IF EXISTS `sp_cierre_caja_registrar_movimiento`$$
CREATE PROCEDURE `sp_cierre_caja_registrar_movimiento`(
    IN p_id_cierre INT,
    IN p_tipo_movimiento VARCHAR(10),
    IN p_monto DECIMAL(10,2),
    IN p_motivo VARCHAR(200),
    IN p_id_usuario INT UNSIGNED,
    OUT p_id_generado INT
)
BEGIN
    DECLARE v_estado VARCHAR(10);

    SELECT estado_caja INTO v_estado
    FROM cierre_caja
    WHERE id_cierre = p_id_cierre AND activo = 1;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cierre de caja no existe.';
    END IF;
    IF v_estado <> 'ABIERTA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La caja ya está cerrada; no se permiten nuevos movimientos.';
    END IF;
    IF UPPER(TRIM(COALESCE(p_tipo_movimiento, ''))) NOT IN ('ENTRADA', 'SALIDA') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo de movimiento debe ser ENTRADA o SALIDA.';
    END IF;
    IF p_monto IS NULL OR p_monto <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El monto del movimiento debe ser mayor que cero.';
    END IF;
    IF TRIM(COALESCE(p_motivo, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El motivo del movimiento es obligatorio.';
    END IF;

    INSERT INTO movimiento_caja (id_cierre, tipo_movimiento, monto, motivo, fecha_movimiento, id_usuario, activo)
    VALUES (p_id_cierre, UPPER(TRIM(p_tipo_movimiento)), p_monto, TRIM(p_motivo), NOW(), p_id_usuario, 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_cierre_caja_listar_movimientos`$$
CREATE PROCEDURE `sp_cierre_caja_listar_movimientos`(IN p_id_cierre INT)
BEGIN
    SELECT
        m.id_movimiento,
        m.id_cierre,
        m.tipo_movimiento,
        m.monto,
        m.motivo,
        m.fecha_movimiento,
        m.id_usuario,
        u.nombre_usuario
    FROM movimiento_caja m
    INNER JOIN usuario u ON u.id_usuario = m.id_usuario
    WHERE m.id_cierre = p_id_cierre AND m.activo = 1
    ORDER BY m.id_movimiento ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_cierre_caja_cerrar`$$
CREATE PROCEDURE `sp_cierre_caja_cerrar`(
    IN p_id_cierre INT,
    IN p_efectivo_contado DECIMAL(10,2),
    IN p_observaciones TEXT
)
BEGIN
    DECLARE v_apertura DATETIME;
    DECLARE v_saldo_inicial DECIMAL(10,2);
    DECLARE v_estado VARCHAR(10);
    DECLARE v_ahora DATETIME;

    DECLARE v_total_fac INT DEFAULT 0;
    DECLARE v_pagadas INT DEFAULT 0;
    DECLARE v_pendientes INT DEFAULT 0;
    DECLARE v_anuladas INT DEFAULT 0;
    DECLARE v_total_ing DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_efectivo DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_tarjeta DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_transf DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_otros DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_entradas DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_salidas DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_esperado DECIMAL(10,2) DEFAULT 0.00;

    SELECT fecha_apertura, saldo_inicial, estado_caja
    INTO v_apertura, v_saldo_inicial, v_estado
    FROM cierre_caja
    WHERE id_cierre = p_id_cierre AND activo = 1;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cierre de caja no existe.';
    END IF;
    IF v_estado <> 'ABIERTA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Esta caja ya fue cerrada y no puede modificarse directamente.';
    END IF;
    IF p_efectivo_contado IS NULL OR p_efectivo_contado < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El efectivo contado debe ser mayor o igual a cero.';
    END IF;

    SET v_ahora = NOW();

    -- Calcular solo facturas efectivamente PAGADAS como ingresos (pendientes y anuladas NO suman ingreso)
    SELECT
        COUNT(*),
        COALESCE(SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%pagad%' THEN 1 ELSE 0 END), 0),
        COALESCE(SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%pendient%' THEN 1 ELSE 0 END), 0),
        COALESCE(SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%anulad%' OR LOWER(ef.descripcion_estado) LIKE '%cancel%' THEN 1 ELSE 0 END), 0),
        COALESCE(SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%pagad%' THEN f.total ELSE 0.00 END), 0.00),
        COALESCE(SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%pagad%' AND LOWER(mp.nombre_metodo) LIKE '%efectivo%' THEN f.total ELSE 0.00 END), 0.00),
        COALESCE(SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%pagad%' AND LOWER(mp.nombre_metodo) LIKE '%tarjeta%' THEN f.total ELSE 0.00 END), 0.00),
        COALESCE(SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%pagad%' AND LOWER(mp.nombre_metodo) LIKE '%transfer%' THEN f.total ELSE 0.00 END), 0.00),
        COALESCE(SUM(CASE WHEN LOWER(ef.descripcion_estado) LIKE '%pagad%'
                               AND LOWER(mp.nombre_metodo) NOT LIKE '%efectivo%'
                               AND LOWER(mp.nombre_metodo) NOT LIKE '%tarjeta%'
                               AND LOWER(mp.nombre_metodo) NOT LIKE '%transfer%'
                          THEN f.total ELSE 0.00 END), 0.00)
    INTO v_total_fac, v_pagadas, v_pendientes, v_anuladas,
         v_total_ing, v_efectivo, v_tarjeta, v_transf, v_otros
    FROM factura f
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    INNER JOIN metodo_pago mp ON mp.id_metodo_pago = f.id_metodo_pago
    WHERE f.activo = 1
      AND f.fecha_emision >= v_apertura
      AND f.fecha_emision <= v_ahora;

    SELECT
        COALESCE(SUM(CASE WHEN tipo_movimiento = 'ENTRADA' THEN monto ELSE 0.00 END), 0.00),
        COALESCE(SUM(CASE WHEN tipo_movimiento = 'SALIDA' THEN monto ELSE 0.00 END), 0.00)
    INTO v_entradas, v_salidas
    FROM movimiento_caja
    WHERE id_cierre = p_id_cierre AND activo = 1;

    SET v_esperado = v_saldo_inicial + v_efectivo + v_entradas - v_salidas;

    UPDATE cierre_caja
    SET fecha_cierre = v_ahora,
        total_facturas = v_total_fac,
        facturas_pagadas = v_pagadas,
        facturas_pendientes = v_pendientes,
        facturas_anuladas = v_anuladas,
        total_ingresos = v_total_ing,
        ingresos_efectivo = v_efectivo,
        ingresos_tarjeta = v_tarjeta,
        ingresos_transferencia = v_transf,
        ingresos_otros = v_otros,
        entradas_efectivo = v_entradas,
        salidas_efectivo = v_salidas,
        efectivo_esperado = v_esperado,
        efectivo_contado = p_efectivo_contado,
        diferencia = (p_efectivo_contado - v_esperado),
        observaciones = COALESCE(NULLIF(TRIM(p_observaciones), ''), observaciones),
        estado_caja = 'CERRADA'
    WHERE id_cierre = p_id_cierre;
END$$

DROP PROCEDURE IF EXISTS `sp_cierre_caja_listar`$$
CREATE PROCEDURE `sp_cierre_caja_listar`(
    IN p_fecha_desde DATE,
    IN p_fecha_hasta DATE,
    IN p_id_usuario INT UNSIGNED
)
BEGIN
    SELECT
        cc.id_cierre,
        cc.fecha_apertura,
        cc.fecha_cierre,
        cc.id_usuario,
        u.nombre_usuario,
        CONCAT(e.nombre_empleado, ' ', e.apellido_empleado) AS nombre_responsable,
        cc.saldo_inicial,
        cc.total_facturas,
        cc.facturas_pagadas,
        cc.facturas_pendientes,
        cc.facturas_anuladas,
        cc.total_ingresos,
        cc.ingresos_efectivo,
        cc.ingresos_tarjeta,
        cc.ingresos_transferencia,
        cc.ingresos_otros,
        cc.entradas_efectivo,
        cc.salidas_efectivo,
        cc.efectivo_esperado,
        cc.efectivo_contado,
        cc.diferencia,
        cc.observaciones,
        cc.estado_caja
    FROM cierre_caja cc
    INNER JOIN usuario u ON u.id_usuario = cc.id_usuario
    INNER JOIN empleado e ON e.num_identidad_empleado = u.num_identidad_empleado
    WHERE cc.activo = 1
      AND (p_fecha_desde IS NULL OR DATE(cc.fecha_apertura) >= p_fecha_desde)
      AND (p_fecha_hasta IS NULL OR DATE(cc.fecha_apertura) <= p_fecha_hasta)
      AND (p_id_usuario IS NULL OR p_id_usuario = 0 OR cc.id_usuario = p_id_usuario)
    ORDER BY cc.id_cierre ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_cierre_caja_facturas_detalle`$$
CREATE PROCEDURE `sp_cierre_caja_facturas_detalle`(IN p_id_cierre INT)
BEGIN
    DECLARE v_apertura DATETIME;
    DECLARE v_cierre DATETIME;

    SELECT fecha_apertura, COALESCE(fecha_cierre, NOW())
    INTO v_apertura, v_cierre
    FROM cierre_caja
    WHERE id_cierre = p_id_cierre AND activo = 1;

    IF v_apertura IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cierre de caja no existe.';
    END IF;

    SELECT
        f.id_factura,
        f.fecha_emision,
        CONCAT(c.nombre, ' ', c.cliente_apellidos) AS nombre_cliente,
        mp.nombre_metodo AS metodo_pago,
        ef.descripcion_estado AS estado_factura,
        f.subtotal,
        f.impuesto,
        f.descuento,
        f.total,
        COALESCE((
            SELECT GROUP_CONCAT(
                DISTINCT COALESCE(s.nombre_servicio, ti.item_descripcion)
                ORDER BY df.id_detalle_factura ASC
                SEPARATOR ', '
            )
            FROM detalle_factura df
            INNER JOIN tipo_item ti ON ti.id_tipo_item = df.id_tipo_item
            LEFT JOIN servicio s ON s.id_servicio = df.id_servicio
            WHERE df.id_factura = f.id_factura AND df.activo = 1
        ), 'Sin ítems') AS tipo_servicio
    FROM factura f
    INNER JOIN cliente c ON c.num_identidad_cliente = f.id_cliente
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    INNER JOIN metodo_pago mp ON mp.id_metodo_pago = f.id_metodo_pago
    WHERE f.activo = 1
      AND f.fecha_emision >= v_apertura
      AND f.fecha_emision <= v_cierre
    ORDER BY f.id_factura ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_cierre_caja_corregir_admin`$$
CREATE PROCEDURE `sp_cierre_caja_corregir_admin`(
    IN p_id_cierre INT,
    IN p_id_usuario_admin INT UNSIGNED,
    IN p_nuevo_efectivo_contado DECIMAL(10,2),
    IN p_motivo_correccion VARCHAR(255)
)
BEGIN
    DECLARE v_estado VARCHAR(10);
    DECLARE v_rol VARCHAR(50);
    DECLARE v_contado_ant DECIMAL(10,2);
    DECLARE v_esperado DECIMAL(10,2);
    DECLARE v_nueva_dif DECIMAL(10,2);

    SELECT r.nombre INTO v_rol
    FROM usuario u
    INNER JOIN rol r ON r.id_rol = u.id_rol
    WHERE u.id_usuario = p_id_usuario_admin AND u.activo = 1;

    IF v_rol IS NULL OR LOWER(v_rol) NOT LIKE '%admin%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo un Administrador autorizado puede registrar correcciones sobre un cierre cerrado.';
    END IF;

    SELECT estado_caja, COALESCE(efectivo_contado, 0.00), efectivo_esperado
    INTO v_estado, v_contado_ant, v_esperado
    FROM cierre_caja
    WHERE id_cierre = p_id_cierre AND activo = 1;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cierre de caja no existe.';
    END IF;
    IF v_estado <> 'CERRADA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo se aplican correcciones auditadas a cierres ya cerrados.';
    END IF;
    IF p_nuevo_efectivo_contado IS NULL OR p_nuevo_efectivo_contado < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nuevo efectivo contado debe ser mayor o igual a cero.';
    END IF;
    IF TRIM(COALESCE(p_motivo_correccion, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Debe indicar el motivo autorizado de la corrección.';
    END IF;

    SET v_nueva_dif = p_nuevo_efectivo_contado - v_esperado;

    INSERT INTO correccion_cierre_caja (
        id_cierre, id_usuario_admin, efectivo_contado_anterior,
        efectivo_contado_nuevo, diferencia_nueva, motivo_correccion, fecha_correccion
    ) VALUES (
        p_id_cierre, p_id_usuario_admin, v_contado_ant,
        p_nuevo_efectivo_contado, v_nueva_dif, TRIM(p_motivo_correccion), NOW()
    );

    UPDATE cierre_caja
    SET efectivo_contado = p_nuevo_efectivo_contado,
        diferencia = v_nueva_dif,
        observaciones = CONCAT(
            COALESCE(observaciones, ''),
            IF(COALESCE(observaciones, '') = '', '', ' | '),
            '[Corrección Admin ', DATE_FORMAT(NOW(), '%Y-%m-%d %H:%i'), ']: ', TRIM(p_motivo_correccion)
        )
    WHERE id_cierre = p_id_cierre;
END$$

DROP PROCEDURE IF EXISTS `sp_cierre_caja_listar_correcciones`$$
CREATE PROCEDURE `sp_cierre_caja_listar_correcciones`(IN p_id_cierre INT)
BEGIN
    SELECT
        c.id_correccion,
        c.id_cierre,
        u.nombre_usuario AS admin_usuario,
        c.efectivo_contado_anterior,
        c.efectivo_contado_nuevo,
        c.diferencia_nueva,
        c.motivo_correccion,
        c.fecha_correccion
    FROM correccion_cierre_caja c
    INNER JOIN usuario u ON u.id_usuario = c.id_usuario_admin
    WHERE c.id_cierre = p_id_cierre
    ORDER BY c.id_correccion ASC;
END$$

DELIMITER ;
