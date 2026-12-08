-- ============================================================================
-- VetCare - 04: Procedimientos Almacenados del Módulo Clínico (9 tablas)
-- Tablas: cita, servicio, cita_servicio, consulta, diagnostico, medicamento,
--         tratamiento_medicamento, vacuna, vacunaciones
-- Motor: MySQL 8.0+ | Esquema: vetcare
-- ============================================================================

USE `vetcare`;

DELIMITER $$

-- ============================================================================
-- 22. CITA (bandera lógica: activo)
-- ============================================================================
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
    ORDER BY ci.fecha_cita DESC, ci.hora_cita DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_cita_obtener_por_id`$$
CREATE PROCEDURE `sp_cita_obtener_por_id`(IN p_id_cita INT)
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
    WHERE ci.id_cita = p_id_cita;
END$$

DROP PROCEDURE IF EXISTS `sp_cita_listar_por_fecha`$$
CREATE PROCEDURE `sp_cita_listar_por_fecha`(
    IN p_fecha_inicio DATE,
    IN p_fecha_fin DATE,
    IN p_id_veterinario INT,
    IN p_incluir_inactivos TINYINT
)
BEGIN
    SELECT
        ci.id_cita,
        ci.fecha_cita,
        ci.hora_cita,
        ci.motivo,
        ci.observaciones,
        ci.activo,
        ci.codigo_paciente,
        p.nombre AS nombre_paciente,
        CONCAT(cl.nombre, ' ', cl.cliente_apellidos) AS nombre_cliente,
        ci.id_veterinario,
        CONCAT(emp.nombre_empleado, ' ', emp.apellido_empleado) AS nombre_veterinario,
        ci.id_estado_cita,
        ec.nombre_estado AS estado_cita
    FROM cita ci
    INNER JOIN paciente p ON p.codigo_paciente = ci.codigo_paciente
    INNER JOIN cliente cl ON cl.num_identidad_cliente = p.id_cliente
    INNER JOIN veterinario v ON v.id_veterinario = ci.id_veterinario
    INNER JOIN empleado emp ON emp.num_identidad_empleado = v.num_identidad_empleado
    INNER JOIN estado_cita ec ON ec.id_estado_cita = ci.id_estado_cita
    WHERE (COALESCE(p_incluir_inactivos, 0) = 1 OR ci.activo = 1)
      AND (p_fecha_inicio IS NULL OR ci.fecha_cita >= p_fecha_inicio)
      AND (p_fecha_fin IS NULL OR ci.fecha_cita <= p_fecha_fin)
      AND (p_id_veterinario IS NULL OR p_id_veterinario = 0 OR ci.id_veterinario = p_id_veterinario)
    ORDER BY ci.fecha_cita ASC, ci.hora_cita ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_cita_insertar`$$
CREATE PROCEDURE `sp_cita_insertar`(
    IN p_fecha_cita DATE,
    IN p_hora_cita TIME,
    IN p_motivo VARCHAR(100),
    IN p_observaciones VARCHAR(200),
    IN p_codigo_paciente VARCHAR(7),
    IN p_id_veterinario INT,
    IN p_id_estado_cita INT,
    IN p_id_usuario INT UNSIGNED,
    OUT p_id_generado INT
)
BEGIN
    IF p_fecha_cita IS NULL OR p_hora_cita IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha y hora de la cita son obligatorias.';
    END IF;
    IF TRIM(COALESCE(p_motivo, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El motivo de la cita es obligatorio.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM paciente WHERE codigo_paciente = p_codigo_paciente AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El paciente no existe o está inactivo.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM veterinario WHERE id_veterinario = p_id_veterinario AND estado = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El veterinario no existe o está inactivo.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM estado_cita WHERE id_estado_cita = p_id_estado_cita AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de cita no existe o está inactivo.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM usuario WHERE id_usuario = p_id_usuario AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario no existe o está inactivo.';
    END IF;

    -- Nota: el trigger bi_cita_evitar_horario_duplicado valida solapamiento de horario automáticamente.
    INSERT INTO cita (
        fecha_cita, hora_cita, motivo, observaciones,
        codigo_paciente, id_veterinario, id_estado_cita, id_usuario, activo
    ) VALUES (
        p_fecha_cita, p_hora_cita, TRIM(p_motivo), NULLIF(TRIM(p_observaciones), ''),
        p_codigo_paciente, p_id_veterinario, p_id_estado_cita, p_id_usuario, 1
    );

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_cita_actualizar`$$
CREATE PROCEDURE `sp_cita_actualizar`(
    IN p_id_cita INT,
    IN p_fecha_cita DATE,
    IN p_hora_cita TIME,
    IN p_motivo VARCHAR(100),
    IN p_observaciones VARCHAR(200),
    IN p_codigo_paciente VARCHAR(7),
    IN p_id_veterinario INT,
    IN p_id_estado_cita INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cita WHERE id_cita = p_id_cita) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cita especificada no existe.';
    END IF;
    IF p_fecha_cita IS NULL OR p_hora_cita IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha y hora de la cita son obligatorias.';
    END IF;
    IF TRIM(COALESCE(p_motivo, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El motivo de la cita es obligatorio.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM paciente WHERE codigo_paciente = p_codigo_paciente AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El paciente no existe o está inactivo.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM veterinario WHERE id_veterinario = p_id_veterinario AND estado = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El veterinario no existe o está inactivo.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM estado_cita WHERE id_estado_cita = p_id_estado_cita AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de cita no existe o está inactivo.';
    END IF;

    UPDATE cita
    SET fecha_cita = p_fecha_cita,
        hora_cita = p_hora_cita,
        motivo = TRIM(p_motivo),
        observaciones = NULLIF(TRIM(p_observaciones), ''),
        codigo_paciente = p_codigo_paciente,
        id_veterinario = p_id_veterinario,
        id_estado_cita = p_id_estado_cita
    WHERE id_cita = p_id_cita;
END$$

DROP PROCEDURE IF EXISTS `sp_cita_cambiar_estado`$$
CREATE PROCEDURE `sp_cita_cambiar_estado`(
    IN p_id_cita INT,
    IN p_id_estado_cita INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cita WHERE id_cita = p_id_cita) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cita no existe.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM estado_cita WHERE id_estado_cita = p_id_estado_cita AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de cita no existe o está inactivo.';
    END IF;

    UPDATE cita SET id_estado_cita = p_id_estado_cita WHERE id_cita = p_id_cita;
END$$

DROP PROCEDURE IF EXISTS `sp_cita_eliminar`$$
CREATE PROCEDURE `sp_cita_eliminar`(IN p_id_cita INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cita WHERE id_cita = p_id_cita) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cita no existe.';
    END IF;
    UPDATE cita SET activo = 0 WHERE id_cita = p_id_cita;
END$$

DROP PROCEDURE IF EXISTS `sp_cita_restaurar`$$
CREATE PROCEDURE `sp_cita_restaurar`(IN p_id_cita INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cita WHERE id_cita = p_id_cita) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cita no existe.';
    END IF;
    UPDATE cita SET activo = 1 WHERE id_cita = p_id_cita;
END$$

-- ============================================================================
-- 23. SERVICIO (bandera lógica nativa: estado)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_servicio_listar`$$
CREATE PROCEDURE `sp_servicio_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_servicio, nombre_servicio, descripcion, precio, estado
    FROM servicio
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR estado = 1
    ORDER BY nombre_servicio ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_servicio_obtener_por_id`$$
CREATE PROCEDURE `sp_servicio_obtener_por_id`(IN p_id_servicio INT)
BEGIN
    SELECT id_servicio, nombre_servicio, descripcion, precio, estado
    FROM servicio
    WHERE id_servicio = p_id_servicio;
END$$

DROP PROCEDURE IF EXISTS `sp_servicio_insertar`$$
CREATE PROCEDURE `sp_servicio_insertar`(
    IN p_nombre_servicio VARCHAR(45),
    IN p_descripcion VARCHAR(100),
    IN p_precio DECIMAL(10,2),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_servicio, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del servicio es obligatorio.';
    END IF;
    IF p_precio IS NULL OR p_precio < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio del servicio debe ser mayor o igual a cero.';
    END IF;

    INSERT INTO servicio (nombre_servicio, descripcion, precio, estado)
    VALUES (TRIM(p_nombre_servicio), NULLIF(TRIM(p_descripcion), ''), p_precio, 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_servicio_actualizar`$$
CREATE PROCEDURE `sp_servicio_actualizar`(
    IN p_id_servicio INT,
    IN p_nombre_servicio VARCHAR(45),
    IN p_descripcion VARCHAR(100),
    IN p_precio DECIMAL(10,2)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM servicio WHERE id_servicio = p_id_servicio) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El servicio no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_servicio, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del servicio es obligatorio.';
    END IF;
    IF p_precio IS NULL OR p_precio < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio del servicio debe ser mayor o igual a cero.';
    END IF;

    UPDATE servicio
    SET nombre_servicio = TRIM(p_nombre_servicio),
        descripcion = NULLIF(TRIM(p_descripcion), ''),
        precio = p_precio
    WHERE id_servicio = p_id_servicio;
END$$

DROP PROCEDURE IF EXISTS `sp_servicio_eliminar`$$
CREATE PROCEDURE `sp_servicio_eliminar`(IN p_id_servicio INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM servicio WHERE id_servicio = p_id_servicio) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El servicio no existe.';
    END IF;
    UPDATE servicio SET estado = 0 WHERE id_servicio = p_id_servicio;
END$$

DROP PROCEDURE IF EXISTS `sp_servicio_restaurar`$$
CREATE PROCEDURE `sp_servicio_restaurar`(IN p_id_servicio INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM servicio WHERE id_servicio = p_id_servicio) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El servicio no existe.';
    END IF;
    UPDATE servicio SET estado = 1 WHERE id_servicio = p_id_servicio;
END$$

-- ============================================================================
-- 24. CITA_SERVICIO (bandera lógica: activo | UNIQUE uq_cita_servicio)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_cita_servicio_listar`$$
CREATE PROCEDURE `sp_cita_servicio_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        cs.id_cita_servicio,
        cs.cantidad,
        cs.id_cita,
        cs.id_servicio,
        s.nombre_servicio,
        s.precio,
        (cs.cantidad * s.precio) AS subtotal_estimado,
        cs.activo
    FROM cita_servicio cs
    INNER JOIN servicio s ON s.id_servicio = cs.id_servicio
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR cs.activo = 1
    ORDER BY cs.id_cita DESC, cs.id_cita_servicio ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_cita_servicio_listar_por_cita`$$
CREATE PROCEDURE `sp_cita_servicio_listar_por_cita`(
    IN p_id_cita INT,
    IN p_incluir_inactivos TINYINT
)
BEGIN
    SELECT
        cs.id_cita_servicio,
        cs.cantidad,
        cs.id_cita,
        cs.id_servicio,
        s.nombre_servicio,
        s.precio,
        (cs.cantidad * s.precio) AS subtotal_estimado,
        cs.activo
    FROM cita_servicio cs
    INNER JOIN servicio s ON s.id_servicio = cs.id_servicio
    WHERE cs.id_cita = p_id_cita
      AND (COALESCE(p_incluir_inactivos, 0) = 1 OR cs.activo = 1)
    ORDER BY s.nombre_servicio ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_cita_servicio_obtener_por_id`$$
CREATE PROCEDURE `sp_cita_servicio_obtener_por_id`(IN p_id_cita_servicio INT)
BEGIN
    SELECT
        cs.id_cita_servicio,
        cs.cantidad,
        cs.id_cita,
        cs.id_servicio,
        s.nombre_servicio,
        s.precio,
        cs.activo
    FROM cita_servicio cs
    INNER JOIN servicio s ON s.id_servicio = cs.id_servicio
    WHERE cs.id_cita_servicio = p_id_cita_servicio;
END$$

DROP PROCEDURE IF EXISTS `sp_cita_servicio_insertar`$$
CREATE PROCEDURE `sp_cita_servicio_insertar`(
    IN p_cantidad INT,
    IN p_id_cita INT,
    IN p_id_servicio INT,
    OUT p_id_generado INT
)
BEGIN
    DECLARE v_existente INT DEFAULT NULL;

    IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad del servicio debe ser mayor que cero.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM cita WHERE id_cita = p_id_cita AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cita no existe o está inactiva.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM servicio WHERE id_servicio = p_id_servicio AND estado = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El servicio no existe o está inactivo.';
    END IF;

    -- Si la combinación existía eliminada lógicamente, reactivarla y actualizar cantidad
    SELECT id_cita_servicio INTO v_existente
    FROM cita_servicio
    WHERE id_cita = p_id_cita AND id_servicio = p_id_servicio
    LIMIT 1;

    IF v_existente IS NOT NULL THEN
        UPDATE cita_servicio
        SET cantidad = p_cantidad, activo = 1
        WHERE id_cita_servicio = v_existente;
        SET p_id_generado = v_existente;
    ELSE
        INSERT INTO cita_servicio (cantidad, id_cita, id_servicio, activo)
        VALUES (p_cantidad, p_id_cita, p_id_servicio, 1);
        SET p_id_generado = LAST_INSERT_ID();
    END IF;
END$$

DROP PROCEDURE IF EXISTS `sp_cita_servicio_actualizar`$$
CREATE PROCEDURE `sp_cita_servicio_actualizar`(
    IN p_id_cita_servicio INT,
    IN p_cantidad INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cita_servicio WHERE id_cita_servicio = p_id_cita_servicio) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de servicio en la cita no existe.';
    END IF;
    IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad debe ser mayor que cero.';
    END IF;

    UPDATE cita_servicio SET cantidad = p_cantidad WHERE id_cita_servicio = p_id_cita_servicio;
END$$

DROP PROCEDURE IF EXISTS `sp_cita_servicio_eliminar`$$
CREATE PROCEDURE `sp_cita_servicio_eliminar`(IN p_id_cita_servicio INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cita_servicio WHERE id_cita_servicio = p_id_cita_servicio) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de servicio en la cita no existe.';
    END IF;
    UPDATE cita_servicio SET activo = 0 WHERE id_cita_servicio = p_id_cita_servicio;
END$$

DROP PROCEDURE IF EXISTS `sp_cita_servicio_restaurar`$$
CREATE PROCEDURE `sp_cita_servicio_restaurar`(IN p_id_cita_servicio INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cita_servicio WHERE id_cita_servicio = p_id_cita_servicio) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de servicio en la cita no existe.';
    END IF;
    UPDATE cita_servicio SET activo = 1 WHERE id_cita_servicio = p_id_cita_servicio;
END$$

-- ============================================================================
-- 25. CONSULTA (bandera lógica: activo)
-- ============================================================================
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
    ORDER BY co.fecha_consulta DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_consulta_obtener_por_id`$$
CREATE PROCEDURE `sp_consulta_obtener_por_id`(IN p_id_consulta INT)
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
    WHERE co.id_consulta = p_id_consulta;
END$$

DROP PROCEDURE IF EXISTS `sp_consulta_listar_por_paciente`$$
CREATE PROCEDURE `sp_consulta_listar_por_paciente`(
    IN p_id_paciente VARCHAR(7),
    IN p_incluir_inactivos TINYINT
)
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
        co.activo
    FROM consulta co
    WHERE co.id_paciente = p_id_paciente
      AND (COALESCE(p_incluir_inactivos, 0) = 1 OR co.activo = 1)
    ORDER BY co.fecha_consulta DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_consulta_insertar`$$
CREATE PROCEDURE `sp_consulta_insertar`(
    IN p_peso_actual DECIMAL(5,2),
    IN p_temperatura DECIMAL(4,1),
    IN p_sintomas TEXT,
    IN p_observaciones TEXT,
    IN p_id_cita INT,
    IN p_id_paciente VARCHAR(7),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_sintomas, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Los síntomas de la consulta son obligatorios.';
    END IF;
    IF p_peso_actual IS NOT NULL AND p_peso_actual <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El peso actual debe ser mayor que cero.';
    END IF;
    IF p_temperatura IS NOT NULL AND p_temperatura <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La temperatura debe ser mayor que cero.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM paciente WHERE codigo_paciente = p_id_paciente AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El paciente no existe o está inactivo.';
    END IF;
    IF p_id_cita IS NOT NULL THEN
        IF NOT EXISTS (
            SELECT 1 FROM cita
            WHERE id_cita = p_id_cita AND activo = 1 AND codigo_paciente = p_id_paciente
        ) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cita asociada no existe, está inactiva o pertenece a otro paciente.';
        END IF;
        IF EXISTS (SELECT 1 FROM consulta WHERE id_cita = p_id_cita) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Esa cita ya tiene una consulta registrada.';
        END IF;
    END IF;

    INSERT INTO consulta (
        peso_actual, temperatura, sintomas, observaciones, id_cita, id_paciente, activo
    ) VALUES (
        p_peso_actual, p_temperatura, TRIM(p_sintomas), NULLIF(TRIM(p_observaciones), ''),
        p_id_cita, p_id_paciente, 1
    );

    SET p_id_generado = LAST_INSERT_ID();

    -- Actualizar el peso registrado del paciente si se informó peso actual
    IF p_peso_actual IS NOT NULL AND p_peso_actual > 0 THEN
        UPDATE paciente SET peso_kg = p_peso_actual WHERE codigo_paciente = p_id_paciente;
    END IF;
END$$

DROP PROCEDURE IF EXISTS `sp_consulta_actualizar`$$
CREATE PROCEDURE `sp_consulta_actualizar`(
    IN p_id_consulta INT,
    IN p_peso_actual DECIMAL(5,2),
    IN p_temperatura DECIMAL(4,1),
    IN p_sintomas TEXT,
    IN p_observaciones TEXT
)
BEGIN
    DECLARE v_id_paciente VARCHAR(7);

    IF NOT EXISTS (SELECT 1 FROM consulta WHERE id_consulta = p_id_consulta) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La consulta no existe.';
    END IF;
    IF TRIM(COALESCE(p_sintomas, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Los síntomas de la consulta son obligatorios.';
    END IF;
    IF p_peso_actual IS NOT NULL AND p_peso_actual <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El peso actual debe ser mayor que cero.';
    END IF;
    IF p_temperatura IS NOT NULL AND p_temperatura <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La temperatura debe ser mayor que cero.';
    END IF;

    SELECT id_paciente INTO v_id_paciente
    FROM consulta
    WHERE id_consulta = p_id_consulta;

    UPDATE consulta
    SET peso_actual = p_peso_actual,
        temperatura = p_temperatura,
        sintomas = TRIM(p_sintomas),
        observaciones = NULLIF(TRIM(p_observaciones), '')
    WHERE id_consulta = p_id_consulta;

    -- Mantener sincronizado el peso actual del paciente, igual que al insertar.
    IF p_peso_actual IS NOT NULL AND p_peso_actual > 0 THEN
        UPDATE paciente SET peso_kg = p_peso_actual WHERE codigo_paciente = v_id_paciente;
    END IF;
END$$

DROP PROCEDURE IF EXISTS `sp_consulta_eliminar`$$
CREATE PROCEDURE `sp_consulta_eliminar`(IN p_id_consulta INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM consulta WHERE id_consulta = p_id_consulta) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La consulta no existe.';
    END IF;
    UPDATE consulta SET activo = 0 WHERE id_consulta = p_id_consulta;
END$$

DROP PROCEDURE IF EXISTS `sp_consulta_restaurar`$$
CREATE PROCEDURE `sp_consulta_restaurar`(IN p_id_consulta INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM consulta WHERE id_consulta = p_id_consulta) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La consulta no existe.';
    END IF;
    UPDATE consulta SET activo = 1 WHERE id_consulta = p_id_consulta;
END$$

-- ============================================================================
-- 26. DIAGNOSTICO (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_diagnostico_listar`$$
CREATE PROCEDURE `sp_diagnostico_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_diagnostico, descripcion, tipo_diagnostico, id_consulta, activo
    FROM diagnostico
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_diagnostico DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_diagnostico_listar_por_consulta`$$
CREATE PROCEDURE `sp_diagnostico_listar_por_consulta`(
    IN p_id_consulta INT,
    IN p_incluir_inactivos TINYINT
)
BEGIN
    SELECT id_diagnostico, descripcion, tipo_diagnostico, id_consulta, activo
    FROM diagnostico
    WHERE id_consulta = p_id_consulta
      AND (COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1)
    ORDER BY id_diagnostico ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_diagnostico_obtener_por_id`$$
CREATE PROCEDURE `sp_diagnostico_obtener_por_id`(IN p_id_diagnostico INT)
BEGIN
    SELECT id_diagnostico, descripcion, tipo_diagnostico, id_consulta, activo
    FROM diagnostico
    WHERE id_diagnostico = p_id_diagnostico;
END$$

DROP PROCEDURE IF EXISTS `sp_diagnostico_insertar`$$
CREATE PROCEDURE `sp_diagnostico_insertar`(
    IN p_descripcion TEXT,
    IN p_tipo_diagnostico VARCHAR(50),
    IN p_id_consulta INT,
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_descripcion, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La descripción del diagnóstico es obligatoria.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM consulta WHERE id_consulta = p_id_consulta AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La consulta no existe o está inactiva.';
    END IF;

    INSERT INTO diagnostico (descripcion, tipo_diagnostico, id_consulta, activo)
    VALUES (TRIM(p_descripcion), NULLIF(TRIM(p_tipo_diagnostico), ''), p_id_consulta, 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_diagnostico_actualizar`$$
CREATE PROCEDURE `sp_diagnostico_actualizar`(
    IN p_id_diagnostico INT,
    IN p_descripcion TEXT,
    IN p_tipo_diagnostico VARCHAR(50)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM diagnostico WHERE id_diagnostico = p_id_diagnostico) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El diagnóstico no existe.';
    END IF;
    IF TRIM(COALESCE(p_descripcion, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La descripción del diagnóstico es obligatoria.';
    END IF;

    UPDATE diagnostico
    SET descripcion = TRIM(p_descripcion),
        tipo_diagnostico = NULLIF(TRIM(p_tipo_diagnostico), '')
    WHERE id_diagnostico = p_id_diagnostico;
END$$

DROP PROCEDURE IF EXISTS `sp_diagnostico_eliminar`$$
CREATE PROCEDURE `sp_diagnostico_eliminar`(IN p_id_diagnostico INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM diagnostico WHERE id_diagnostico = p_id_diagnostico) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El diagnóstico no existe.';
    END IF;
    UPDATE diagnostico SET activo = 0 WHERE id_diagnostico = p_id_diagnostico;
END$$

DROP PROCEDURE IF EXISTS `sp_diagnostico_restaurar`$$
CREATE PROCEDURE `sp_diagnostico_restaurar`(IN p_id_diagnostico INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM diagnostico WHERE id_diagnostico = p_id_diagnostico) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El diagnóstico no existe.';
    END IF;
    UPDATE diagnostico SET activo = 1 WHERE id_diagnostico = p_id_diagnostico;
END$$

-- ============================================================================
-- 27. MEDICAMENTO (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_medicamento_listar`$$
CREATE PROCEDURE `sp_medicamento_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        id_medicamento, nombre_medicamento, presentacion, descripcion,
        fecha_fabricacion, fecha_vencimiento, activo
    FROM medicamento
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY nombre_medicamento ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_medicamento_obtener_por_id`$$
CREATE PROCEDURE `sp_medicamento_obtener_por_id`(IN p_id_medicamento INT)
BEGIN
    SELECT
        id_medicamento, nombre_medicamento, presentacion, descripcion,
        fecha_fabricacion, fecha_vencimiento, activo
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
        fecha_fabricacion, fecha_vencimiento, activo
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
        nombre_medicamento, presentacion, descripcion, fecha_fabricacion, fecha_vencimiento, activo
    ) VALUES (
        TRIM(p_nombre_medicamento), NULLIF(TRIM(p_presentacion), ''), NULLIF(TRIM(p_descripcion), ''),
        p_fecha_fabricacion, p_fecha_vencimiento, 1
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
    IN p_fecha_vencimiento DATE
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
        fecha_vencimiento = p_fecha_vencimiento
    WHERE id_medicamento = p_id_medicamento;
END$$

DROP PROCEDURE IF EXISTS `sp_medicamento_eliminar`$$
CREATE PROCEDURE `sp_medicamento_eliminar`(IN p_id_medicamento INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM medicamento WHERE id_medicamento = p_id_medicamento) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El medicamento no existe.';
    END IF;
    UPDATE medicamento SET activo = 0 WHERE id_medicamento = p_id_medicamento;
END$$

DROP PROCEDURE IF EXISTS `sp_medicamento_restaurar`$$
CREATE PROCEDURE `sp_medicamento_restaurar`(IN p_id_medicamento INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM medicamento WHERE id_medicamento = p_id_medicamento) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El medicamento no existe.';
    END IF;
    UPDATE medicamento SET activo = 1 WHERE id_medicamento = p_id_medicamento;
END$$

-- ============================================================================
-- 28. TRATAMIENTO_MEDICAMENTO (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_tratamiento_medicamento_listar`$$
CREATE PROCEDURE `sp_tratamiento_medicamento_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        tm.id_tratamiento_medicamento,
        tm.dosis,
        tm.duracion_dias,
        tm.frecuencia,
        tm.id_medicamento,
        m.nombre_medicamento,
        m.presentacion,
        tm.consulta_id_consulta,
        tm.activo
    FROM tratamiento_medicamento tm
    INNER JOIN medicamento m ON m.id_medicamento = tm.id_medicamento
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR tm.activo = 1
    ORDER BY tm.id_tratamiento_medicamento DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_tratamiento_medicamento_listar_por_consulta`$$
CREATE PROCEDURE `sp_tratamiento_medicamento_listar_por_consulta`(
    IN p_id_consulta INT,
    IN p_incluir_inactivos TINYINT
)
BEGIN
    SELECT
        tm.id_tratamiento_medicamento,
        tm.dosis,
        tm.duracion_dias,
        tm.frecuencia,
        tm.id_medicamento,
        m.nombre_medicamento,
        m.presentacion,
        tm.consulta_id_consulta,
        tm.activo
    FROM tratamiento_medicamento tm
    INNER JOIN medicamento m ON m.id_medicamento = tm.id_medicamento
    WHERE tm.consulta_id_consulta = p_id_consulta
      AND (COALESCE(p_incluir_inactivos, 0) = 1 OR tm.activo = 1)
    ORDER BY tm.id_tratamiento_medicamento ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_tratamiento_medicamento_obtener_por_id`$$
CREATE PROCEDURE `sp_tratamiento_medicamento_obtener_por_id`(IN p_id_tratamiento_medicamento INT)
BEGIN
    SELECT
        tm.id_tratamiento_medicamento,
        tm.dosis,
        tm.duracion_dias,
        tm.frecuencia,
        tm.id_medicamento,
        m.nombre_medicamento,
        tm.consulta_id_consulta,
        tm.activo
    FROM tratamiento_medicamento tm
    INNER JOIN medicamento m ON m.id_medicamento = tm.id_medicamento
    WHERE tm.id_tratamiento_medicamento = p_id_tratamiento_medicamento;
END$$

DROP PROCEDURE IF EXISTS `sp_tratamiento_medicamento_insertar`$$
CREATE PROCEDURE `sp_tratamiento_medicamento_insertar`(
    IN p_dosis VARCHAR(80),
    IN p_duracion_dias INT,
    IN p_frecuencia VARCHAR(80),
    IN p_id_medicamento INT,
    IN p_consulta_id_consulta INT,
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_dosis, '')) = '' OR TRIM(COALESCE(p_frecuencia, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La dosis y frecuencia son obligatorias.';
    END IF;
    IF p_duracion_dias IS NULL OR p_duracion_dias <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La duración en días debe ser mayor que cero.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM medicamento WHERE id_medicamento = p_id_medicamento AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El medicamento no existe o está inactivo.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM consulta WHERE id_consulta = p_consulta_id_consulta AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La consulta no existe o está inactiva.';
    END IF;

    INSERT INTO tratamiento_medicamento (
        dosis, duracion_dias, frecuencia, id_medicamento, consulta_id_consulta, activo
    ) VALUES (
        TRIM(p_dosis), p_duracion_dias, TRIM(p_frecuencia), p_id_medicamento, p_consulta_id_consulta, 1
    );

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_tratamiento_medicamento_actualizar`$$
CREATE PROCEDURE `sp_tratamiento_medicamento_actualizar`(
    IN p_id_tratamiento_medicamento INT,
    IN p_dosis VARCHAR(80),
    IN p_duracion_dias INT,
    IN p_frecuencia VARCHAR(80),
    IN p_id_medicamento INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM tratamiento_medicamento WHERE id_tratamiento_medicamento = p_id_tratamiento_medicamento) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tratamiento no existe.';
    END IF;
    IF TRIM(COALESCE(p_dosis, '')) = '' OR TRIM(COALESCE(p_frecuencia, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La dosis y frecuencia son obligatorias.';
    END IF;
    IF p_duracion_dias IS NULL OR p_duracion_dias <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La duración en días debe ser mayor que cero.';
    END IF;

    UPDATE tratamiento_medicamento
    SET dosis = TRIM(p_dosis),
        duracion_dias = p_duracion_dias,
        frecuencia = TRIM(p_frecuencia),
        id_medicamento = p_id_medicamento
    WHERE id_tratamiento_medicamento = p_id_tratamiento_medicamento;
END$$

DROP PROCEDURE IF EXISTS `sp_tratamiento_medicamento_eliminar`$$
CREATE PROCEDURE `sp_tratamiento_medicamento_eliminar`(IN p_id_tratamiento_medicamento INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM tratamiento_medicamento WHERE id_tratamiento_medicamento = p_id_tratamiento_medicamento) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tratamiento no existe.';
    END IF;
    UPDATE tratamiento_medicamento SET activo = 0 WHERE id_tratamiento_medicamento = p_id_tratamiento_medicamento;
END$$

DROP PROCEDURE IF EXISTS `sp_tratamiento_medicamento_restaurar`$$
CREATE PROCEDURE `sp_tratamiento_medicamento_restaurar`(IN p_id_tratamiento_medicamento INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM tratamiento_medicamento WHERE id_tratamiento_medicamento = p_id_tratamiento_medicamento) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tratamiento no existe.';
    END IF;
    UPDATE tratamiento_medicamento SET activo = 1 WHERE id_tratamiento_medicamento = p_id_tratamiento_medicamento;
END$$

-- ============================================================================
-- 29. VACUNA (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_vacuna_listar`$$
CREATE PROCEDURE `sp_vacuna_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_vacuna, nombre_vacuna, descripcion, activo
    FROM vacuna
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY nombre_vacuna ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_vacuna_obtener_por_id`$$
CREATE PROCEDURE `sp_vacuna_obtener_por_id`(IN p_id_vacuna INT)
BEGIN
    SELECT id_vacuna, nombre_vacuna, descripcion, activo
    FROM vacuna
    WHERE id_vacuna = p_id_vacuna;
END$$

DROP PROCEDURE IF EXISTS `sp_vacuna_insertar`$$
CREATE PROCEDURE `sp_vacuna_insertar`(
    IN p_nombre_vacuna VARCHAR(100),
    IN p_descripcion VARCHAR(200),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_vacuna, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la vacuna es obligatorio.';
    END IF;

    INSERT INTO vacuna (nombre_vacuna, descripcion, activo)
    VALUES (TRIM(p_nombre_vacuna), NULLIF(TRIM(p_descripcion), ''), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_vacuna_actualizar`$$
CREATE PROCEDURE `sp_vacuna_actualizar`(
    IN p_id_vacuna INT,
    IN p_nombre_vacuna VARCHAR(100),
    IN p_descripcion VARCHAR(200)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM vacuna WHERE id_vacuna = p_id_vacuna) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La vacuna no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_vacuna, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la vacuna es obligatorio.';
    END IF;

    UPDATE vacuna
    SET nombre_vacuna = TRIM(p_nombre_vacuna),
        descripcion = NULLIF(TRIM(p_descripcion), '')
    WHERE id_vacuna = p_id_vacuna;
END$$

DROP PROCEDURE IF EXISTS `sp_vacuna_eliminar`$$
CREATE PROCEDURE `sp_vacuna_eliminar`(IN p_id_vacuna INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM vacuna WHERE id_vacuna = p_id_vacuna) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La vacuna no existe.';
    END IF;
    UPDATE vacuna SET activo = 0 WHERE id_vacuna = p_id_vacuna;
END$$

DROP PROCEDURE IF EXISTS `sp_vacuna_restaurar`$$
CREATE PROCEDURE `sp_vacuna_restaurar`(IN p_id_vacuna INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM vacuna WHERE id_vacuna = p_id_vacuna) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La vacuna no existe.';
    END IF;
    UPDATE vacuna SET activo = 1 WHERE id_vacuna = p_id_vacuna;
END$$

-- ============================================================================
-- 30. VACUNACIONES (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_vacunaciones_listar`$$
CREATE PROCEDURE `sp_vacunaciones_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        va.id_aplicacion,
        va.fecha_aplicacion,
        va.proxima_dosis,
        va.lote,
        va.id_paciente,
        p.nombre AS nombre_paciente,
        va.id_vacuna,
        vac.nombre_vacuna,
        va.id_veterinario,
        CONCAT(emp.nombre_empleado, ' ', emp.apellido_empleado) AS nombre_veterinario,
        va.id_consulta,
        va.activo
    FROM vacunaciones va
    INNER JOIN paciente p ON p.codigo_paciente = va.id_paciente
    INNER JOIN vacuna vac ON vac.id_vacuna = va.id_vacuna
    INNER JOIN veterinario v ON v.id_veterinario = va.id_veterinario
    INNER JOIN empleado emp ON emp.num_identidad_empleado = v.num_identidad_empleado
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR va.activo = 1
    ORDER BY va.fecha_aplicacion DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_vacunaciones_listar_por_paciente`$$
CREATE PROCEDURE `sp_vacunaciones_listar_por_paciente`(
    IN p_id_paciente VARCHAR(7),
    IN p_incluir_inactivos TINYINT
)
BEGIN
    SELECT
        va.id_aplicacion,
        va.fecha_aplicacion,
        va.proxima_dosis,
        va.lote,
        va.id_paciente,
        va.id_vacuna,
        vac.nombre_vacuna,
        va.id_veterinario,
        CONCAT(emp.nombre_empleado, ' ', emp.apellido_empleado) AS nombre_veterinario,
        va.id_consulta,
        va.activo
    FROM vacunaciones va
    INNER JOIN vacuna vac ON vac.id_vacuna = va.id_vacuna
    INNER JOIN veterinario v ON v.id_veterinario = va.id_veterinario
    INNER JOIN empleado emp ON emp.num_identidad_empleado = v.num_identidad_empleado
    WHERE va.id_paciente = p_id_paciente
      AND (COALESCE(p_incluir_inactivos, 0) = 1 OR va.activo = 1)
    ORDER BY va.fecha_aplicacion DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_vacunaciones_obtener_por_id`$$
CREATE PROCEDURE `sp_vacunaciones_obtener_por_id`(IN p_id_aplicacion INT)
BEGIN
    SELECT
        va.id_aplicacion,
        va.fecha_aplicacion,
        va.proxima_dosis,
        va.lote,
        va.id_paciente,
        va.id_vacuna,
        vac.nombre_vacuna,
        va.id_veterinario,
        va.id_consulta,
        va.activo
    FROM vacunaciones va
    INNER JOIN vacuna vac ON vac.id_vacuna = va.id_vacuna
    WHERE va.id_aplicacion = p_id_aplicacion;
END$$

DROP PROCEDURE IF EXISTS `sp_vacunaciones_insertar`$$
CREATE PROCEDURE `sp_vacunaciones_insertar`(
    IN p_fecha_aplicacion DATE,
    IN p_proxima_dosis DATE,
    IN p_lote VARCHAR(50),
    IN p_id_paciente VARCHAR(7),
    IN p_id_vacuna INT,
    IN p_id_veterinario INT,
    IN p_id_consulta INT,
    OUT p_id_generado INT
)
BEGIN
    IF p_fecha_aplicacion IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de aplicación es obligatoria.';
    END IF;
    IF p_proxima_dosis IS NOT NULL AND p_proxima_dosis < p_fecha_aplicacion THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La próxima dosis no puede ser anterior a la fecha de aplicación.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM paciente WHERE codigo_paciente = p_id_paciente AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El paciente no existe o está inactivo.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM vacuna WHERE id_vacuna = p_id_vacuna AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La vacuna no existe o está inactiva.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM veterinario WHERE id_veterinario = p_id_veterinario AND estado = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El veterinario no existe o está inactivo.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM consulta WHERE id_consulta = p_id_consulta AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La consulta no existe o está inactiva.';
    END IF;

    INSERT INTO vacunaciones (
        fecha_aplicacion, proxima_dosis, lote, id_paciente, id_vacuna, id_veterinario, id_consulta, activo
    ) VALUES (
        p_fecha_aplicacion, p_proxima_dosis, NULLIF(TRIM(p_lote), ''),
        p_id_paciente, p_id_vacuna, p_id_veterinario, p_id_consulta, 1
    );

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_vacunaciones_actualizar`$$
CREATE PROCEDURE `sp_vacunaciones_actualizar`(
    IN p_id_aplicacion INT,
    IN p_fecha_aplicacion DATE,
    IN p_proxima_dosis DATE,
    IN p_lote VARCHAR(50),
    IN p_id_vacuna INT,
    IN p_id_veterinario INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM vacunaciones WHERE id_aplicacion = p_id_aplicacion) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de vacunación no existe.';
    END IF;
    IF p_fecha_aplicacion IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de aplicación es obligatoria.';
    END IF;
    IF p_proxima_dosis IS NOT NULL AND p_proxima_dosis < p_fecha_aplicacion THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La próxima dosis no puede ser anterior a la fecha de aplicación.';
    END IF;

    UPDATE vacunaciones
    SET fecha_aplicacion = p_fecha_aplicacion,
        proxima_dosis = p_proxima_dosis,
        lote = NULLIF(TRIM(p_lote), ''),
        id_vacuna = p_id_vacuna,
        id_veterinario = p_id_veterinario
    WHERE id_aplicacion = p_id_aplicacion;
END$$

DROP PROCEDURE IF EXISTS `sp_vacunaciones_eliminar`$$
CREATE PROCEDURE `sp_vacunaciones_eliminar`(IN p_id_aplicacion INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM vacunaciones WHERE id_aplicacion = p_id_aplicacion) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de vacunación no existe.';
    END IF;
    UPDATE vacunaciones SET activo = 0 WHERE id_aplicacion = p_id_aplicacion;
END$$

DROP PROCEDURE IF EXISTS `sp_vacunaciones_restaurar`$$
CREATE PROCEDURE `sp_vacunaciones_restaurar`(IN p_id_aplicacion INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM vacunaciones WHERE id_aplicacion = p_id_aplicacion) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de vacunación no existe.';
    END IF;
    UPDATE vacunaciones SET activo = 1 WHERE id_aplicacion = p_id_aplicacion;
END$$

DELIMITER ;
