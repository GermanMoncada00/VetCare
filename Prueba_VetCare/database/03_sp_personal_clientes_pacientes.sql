-- ============================================================================
-- VetCare - 03: Procedimientos Almacenados de Personal, Seguridad, Agenda,
--               Clientes y Pacientes (7 tablas)
-- Motor: MySQL 8.0+ | Esquema: vetcare
-- ============================================================================

USE `vetcare`;

DELIMITER $$

-- ============================================================================
-- 15. EMPLEADO (PK: num_identidad_empleado | bandera lógica nativa: estado)
-- ============================================================================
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
    ORDER BY e.nombre_empleado ASC, e.apellido_empleado ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_empleado_obtener_por_id`$$
CREATE PROCEDURE `sp_empleado_obtener_por_id`(IN p_num_identidad_empleado VARCHAR(13))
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
    WHERE e.num_identidad_empleado = p_num_identidad_empleado;
END$$

DROP PROCEDURE IF EXISTS `sp_empleado_buscar`$$
CREATE PROCEDURE `sp_empleado_buscar`(
    IN p_termino VARCHAR(100),
    IN p_incluir_inactivos TINYINT
)
BEGIN
    DECLARE v_like VARCHAR(105);
    SET v_like = CONCAT('%', TRIM(COALESCE(p_termino, '')), '%');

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
    WHERE (COALESCE(p_incluir_inactivos, 0) = 1 OR e.estado = 1)
      AND (
          e.num_identidad_empleado LIKE v_like
          OR e.nombre_empleado LIKE v_like
          OR e.apellido_empleado LIKE v_like
          OR e.correo_electronico_empleado LIKE v_like
          OR te.nombre_tipo_empleado LIKE v_like
      )
    ORDER BY e.nombre_empleado ASC, e.apellido_empleado ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_empleado_insertar`$$
CREATE PROCEDURE `sp_empleado_insertar`(
    IN p_num_identidad_empleado VARCHAR(13),
    IN p_nombre_empleado VARCHAR(30),
    IN p_apellido_empleado VARCHAR(30),
    IN p_telefono_empleado VARCHAR(9),
    IN p_correo_electronico_empleado VARCHAR(100),
    IN p_id_tipo_empleado INT
)
BEGIN
    IF TRIM(COALESCE(p_num_identidad_empleado, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El número de identidad del empleado es obligatorio.';
    END IF;
    IF TRIM(COALESCE(p_nombre_empleado, '')) = '' OR TRIM(COALESCE(p_apellido_empleado, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre y apellido del empleado son obligatorios.';
    END IF;
    IF TRIM(COALESCE(p_telefono_empleado, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El teléfono del empleado es obligatorio.';
    END IF;
    IF TRIM(COALESCE(p_correo_electronico_empleado, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El correo electrónico del empleado es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM empleado WHERE num_identidad_empleado = TRIM(p_num_identidad_empleado)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe un empleado con ese número de identidad.';
    END IF;
    IF EXISTS (SELECT 1 FROM empleado WHERE correo_electronico_empleado = TRIM(p_correo_electronico_empleado)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe un empleado con ese correo electrónico.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM tipo_empleado WHERE id_tipo_empleado = p_id_tipo_empleado AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo de empleado no existe o está inactivo.';
    END IF;

    INSERT INTO empleado (
        num_identidad_empleado, nombre_empleado, apellido_empleado,
        telefono_empleado, correo_electronico_empleado, estado, id_tipo_empleado
    ) VALUES (
        TRIM(p_num_identidad_empleado), TRIM(p_nombre_empleado), TRIM(p_apellido_empleado),
        TRIM(p_telefono_empleado), TRIM(p_correo_electronico_empleado), 1, p_id_tipo_empleado
    );
END$$

DROP PROCEDURE IF EXISTS `sp_empleado_actualizar`$$
CREATE PROCEDURE `sp_empleado_actualizar`(
    IN p_num_identidad_empleado VARCHAR(13),
    IN p_nombre_empleado VARCHAR(30),
    IN p_apellido_empleado VARCHAR(30),
    IN p_telefono_empleado VARCHAR(9),
    IN p_correo_electronico_empleado VARCHAR(100),
    IN p_id_tipo_empleado INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM empleado WHERE num_identidad_empleado = p_num_identidad_empleado) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El empleado no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_empleado, '')) = '' OR TRIM(COALESCE(p_apellido_empleado, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre y apellido del empleado son obligatorios.';
    END IF;
    IF TRIM(COALESCE(p_telefono_empleado, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El teléfono del empleado es obligatorio.';
    END IF;
    IF TRIM(COALESCE(p_correo_electronico_empleado, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El correo electrónico del empleado es obligatorio.';
    END IF;
    IF EXISTS (
        SELECT 1 FROM empleado
        WHERE correo_electronico_empleado = TRIM(p_correo_electronico_empleado)
          AND num_identidad_empleado <> p_num_identidad_empleado
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otro empleado con ese correo electrónico.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM tipo_empleado WHERE id_tipo_empleado = p_id_tipo_empleado) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo de empleado no existe.';
    END IF;

    UPDATE empleado
    SET nombre_empleado = TRIM(p_nombre_empleado),
        apellido_empleado = TRIM(p_apellido_empleado),
        telefono_empleado = TRIM(p_telefono_empleado),
        correo_electronico_empleado = TRIM(p_correo_electronico_empleado),
        id_tipo_empleado = p_id_tipo_empleado
    WHERE num_identidad_empleado = p_num_identidad_empleado;
END$$

DROP PROCEDURE IF EXISTS `sp_empleado_eliminar`$$
CREATE PROCEDURE `sp_empleado_eliminar`(IN p_num_identidad_empleado VARCHAR(13))
BEGIN
    IF NOT EXISTS (SELECT 1 FROM empleado WHERE num_identidad_empleado = p_num_identidad_empleado) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El empleado no existe.';
    END IF;
    UPDATE empleado SET estado = 0 WHERE num_identidad_empleado = p_num_identidad_empleado;
END$$

DROP PROCEDURE IF EXISTS `sp_empleado_restaurar`$$
CREATE PROCEDURE `sp_empleado_restaurar`(IN p_num_identidad_empleado VARCHAR(13))
BEGIN
    IF NOT EXISTS (SELECT 1 FROM empleado WHERE num_identidad_empleado = p_num_identidad_empleado) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El empleado no existe.';
    END IF;
    UPDATE empleado SET estado = 1 WHERE num_identidad_empleado = p_num_identidad_empleado;
END$$

-- ============================================================================
-- 16. VETERINARIO (bandera lógica nativa: estado)
-- ============================================================================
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
    ORDER BY e.nombre_empleado ASC, e.apellido_empleado ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_veterinario_obtener_por_id`$$
CREATE PROCEDURE `sp_veterinario_obtener_por_id`(IN p_id_veterinario INT)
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
    WHERE v.id_veterinario = p_id_veterinario;
END$$

DROP PROCEDURE IF EXISTS `sp_veterinario_insertar`$$
CREATE PROCEDURE `sp_veterinario_insertar`(
    IN p_codigo_colegiado INT,
    IN p_num_identidad_empleado VARCHAR(13),
    IN p_id_especialidad INT,
    OUT p_id_generado INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM empleado WHERE num_identidad_empleado = p_num_identidad_empleado AND estado = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El empleado no existe o está inactivo.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM especialidad WHERE id_especialidad = p_id_especialidad AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La especialidad no existe o está inactiva.';
    END IF;
    IF EXISTS (SELECT 1 FROM veterinario WHERE num_identidad_empleado = p_num_identidad_empleado) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ese empleado ya está registrado como veterinario.';
    END IF;
    IF p_codigo_colegiado IS NOT NULL AND EXISTS (SELECT 1 FROM veterinario WHERE codigo_colegiado = p_codigo_colegiado) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe un veterinario con ese código de colegiado.';
    END IF;

    INSERT INTO veterinario (codigo_colegiado, estado, num_identidad_empleado, id_especialidad)
    VALUES (p_codigo_colegiado, 1, p_num_identidad_empleado, p_id_especialidad);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_veterinario_actualizar`$$
CREATE PROCEDURE `sp_veterinario_actualizar`(
    IN p_id_veterinario INT,
    IN p_codigo_colegiado INT,
    IN p_id_especialidad INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM veterinario WHERE id_veterinario = p_id_veterinario) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El veterinario no existe.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM especialidad WHERE id_especialidad = p_id_especialidad) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La especialidad no existe.';
    END IF;
    IF p_codigo_colegiado IS NOT NULL AND EXISTS (
        SELECT 1 FROM veterinario
        WHERE codigo_colegiado = p_codigo_colegiado AND id_veterinario <> p_id_veterinario
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otro veterinario con ese código de colegiado.';
    END IF;

    UPDATE veterinario
    SET codigo_colegiado = p_codigo_colegiado,
        id_especialidad = p_id_especialidad
    WHERE id_veterinario = p_id_veterinario;
END$$

DROP PROCEDURE IF EXISTS `sp_veterinario_eliminar`$$
CREATE PROCEDURE `sp_veterinario_eliminar`(IN p_id_veterinario INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM veterinario WHERE id_veterinario = p_id_veterinario) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El veterinario no existe.';
    END IF;
    UPDATE veterinario SET estado = 0 WHERE id_veterinario = p_id_veterinario;
END$$

DROP PROCEDURE IF EXISTS `sp_veterinario_restaurar`$$
CREATE PROCEDURE `sp_veterinario_restaurar`(IN p_id_veterinario INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM veterinario WHERE id_veterinario = p_id_veterinario) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El veterinario no existe.';
    END IF;
    UPDATE veterinario SET estado = 1 WHERE id_veterinario = p_id_veterinario;
END$$

-- ============================================================================
-- 17. USUARIO (PK: INT UNSIGNED | bandera lógica nativa: activo)
-- ============================================================================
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
        r.nombre AS nombre_rol
    FROM usuario u
    INNER JOIN empleado e ON e.num_identidad_empleado = u.num_identidad_empleado
    INNER JOIN rol r ON r.id_rol = u.id_rol
    WHERE u.nombre_usuario = TRIM(p_nombre_usuario)
      AND u.activo = 1
      AND e.estado = 1
      AND r.activo = 1
    LIMIT 1;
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
    ORDER BY u.nombre_usuario ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_usuario_obtener_por_id`$$
CREATE PROCEDURE `sp_usuario_obtener_por_id`(IN p_id_usuario INT UNSIGNED)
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
    WHERE u.id_usuario = p_id_usuario;
END$$

DROP PROCEDURE IF EXISTS `sp_usuario_insertar`$$
CREATE PROCEDURE `sp_usuario_insertar`(
    IN p_nombre_usuario VARCHAR(50),
    IN p_contrasena_hash VARCHAR(255),
    IN p_num_identidad_empleado VARCHAR(13),
    IN p_id_rol INT,
    OUT p_id_generado INT UNSIGNED
)
BEGIN
    IF TRIM(COALESCE(p_nombre_usuario, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de usuario es obligatorio.';
    END IF;
    IF TRIM(COALESCE(p_contrasena_hash, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El hash de la contraseña es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM usuario WHERE nombre_usuario = TRIM(p_nombre_usuario)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe ese nombre de usuario.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM empleado WHERE num_identidad_empleado = p_num_identidad_empleado AND estado = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El empleado no existe o está inactivo.';
    END IF;
    IF EXISTS (SELECT 1 FROM usuario WHERE num_identidad_empleado = p_num_identidad_empleado) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ese empleado ya tiene un usuario asignado.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM rol WHERE id_rol = p_id_rol AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El rol seleccionado no existe o está inactivo.';
    END IF;

    INSERT INTO usuario (nombre_usuario, `contraseña_hash`, activo, num_identidad_empleado, id_rol)
    VALUES (TRIM(p_nombre_usuario), p_contrasena_hash, 1, p_num_identidad_empleado, p_id_rol);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_usuario_actualizar`$$
CREATE PROCEDURE `sp_usuario_actualizar`(
    IN p_id_usuario INT UNSIGNED,
    IN p_nombre_usuario VARCHAR(50),
    IN p_id_rol INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM usuario WHERE id_usuario = p_id_usuario) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_usuario, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de usuario es obligatorio.';
    END IF;
    IF EXISTS (
        SELECT 1 FROM usuario
        WHERE nombre_usuario = TRIM(p_nombre_usuario) AND id_usuario <> p_id_usuario
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otro usuario con ese nombre.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM rol WHERE id_rol = p_id_rol) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El rol no existe.';
    END IF;

    UPDATE usuario
    SET nombre_usuario = TRIM(p_nombre_usuario),
        id_rol = p_id_rol
    WHERE id_usuario = p_id_usuario;
END$$

DROP PROCEDURE IF EXISTS `sp_usuario_cambiar_contrasena`$$
CREATE PROCEDURE `sp_usuario_cambiar_contrasena`(
    IN p_id_usuario INT UNSIGNED,
    IN p_nueva_contrasena_hash VARCHAR(255)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM usuario WHERE id_usuario = p_id_usuario) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario no existe.';
    END IF;
    IF TRIM(COALESCE(p_nueva_contrasena_hash, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La nueva contraseña no puede estar vacía.';
    END IF;

    UPDATE usuario
    SET `contraseña_hash` = p_nueva_contrasena_hash
    WHERE id_usuario = p_id_usuario;
END$$

DROP PROCEDURE IF EXISTS `sp_usuario_eliminar`$$
CREATE PROCEDURE `sp_usuario_eliminar`(IN p_id_usuario INT UNSIGNED)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM usuario WHERE id_usuario = p_id_usuario) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario no existe.';
    END IF;
    UPDATE usuario SET activo = 0 WHERE id_usuario = p_id_usuario;
END$$

DROP PROCEDURE IF EXISTS `sp_usuario_restaurar`$$
CREATE PROCEDURE `sp_usuario_restaurar`(IN p_id_usuario INT UNSIGNED)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM usuario WHERE id_usuario = p_id_usuario) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario no existe.';
    END IF;
    UPDATE usuario SET activo = 1 WHERE id_usuario = p_id_usuario;
END$$

-- ============================================================================
-- 18. HORARIO_VETERINARIO (bandera lógica nativa: estado)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_horario_veterinario_listar`$$
CREATE PROCEDURE `sp_horario_veterinario_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        h.id_horario,
        h.dias_semana,
        h.hora_inicio,
        h.hora_fin,
        h.estado,
        h.id_veterinario,
        CONCAT(e.nombre_empleado, ' ', e.apellido_empleado) AS nombre_veterinario
    FROM horario_veterinario h
    INNER JOIN veterinario v ON v.id_veterinario = h.id_veterinario
    INNER JOIN empleado e ON e.num_identidad_empleado = v.num_identidad_empleado
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR h.estado = 1
    ORDER BY h.id_veterinario ASC, h.dias_semana ASC, h.hora_inicio ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_horario_veterinario_listar_por_veterinario`$$
CREATE PROCEDURE `sp_horario_veterinario_listar_por_veterinario`(
    IN p_id_veterinario INT,
    IN p_incluir_inactivos TINYINT
)
BEGIN
    SELECT id_horario, dias_semana, hora_inicio, hora_fin, estado, id_veterinario
    FROM horario_veterinario
    WHERE id_veterinario = p_id_veterinario
      AND (COALESCE(p_incluir_inactivos, 0) = 1 OR estado = 1)
    ORDER BY dias_semana ASC, hora_inicio ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_horario_veterinario_obtener_por_id`$$
CREATE PROCEDURE `sp_horario_veterinario_obtener_por_id`(IN p_id_horario INT)
BEGIN
    SELECT id_horario, dias_semana, hora_inicio, hora_fin, estado, id_veterinario
    FROM horario_veterinario
    WHERE id_horario = p_id_horario;
END$$

DROP PROCEDURE IF EXISTS `sp_horario_veterinario_insertar`$$
CREATE PROCEDURE `sp_horario_veterinario_insertar`(
    IN p_dias_semana INT,
    IN p_hora_inicio TIME,
    IN p_hora_fin TIME,
    IN p_id_veterinario INT,
    OUT p_id_generado INT
)
BEGIN
    IF p_hora_inicio IS NULL OR p_hora_fin IS NULL OR p_hora_fin <= p_hora_inicio THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La hora de fin debe ser posterior a la hora de inicio.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM veterinario WHERE id_veterinario = p_id_veterinario AND estado = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El veterinario no existe o está inactivo.';
    END IF;

    INSERT INTO horario_veterinario (dias_semana, hora_inicio, hora_fin, estado, id_veterinario)
    VALUES (p_dias_semana, p_hora_inicio, p_hora_fin, 1, p_id_veterinario);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_horario_veterinario_actualizar`$$
CREATE PROCEDURE `sp_horario_veterinario_actualizar`(
    IN p_id_horario INT,
    IN p_dias_semana INT,
    IN p_hora_inicio TIME,
    IN p_hora_fin TIME,
    IN p_id_veterinario INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM horario_veterinario WHERE id_horario = p_id_horario) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El horario no existe.';
    END IF;
    IF p_hora_inicio IS NULL OR p_hora_fin IS NULL OR p_hora_fin <= p_hora_inicio THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La hora de fin debe ser posterior a la hora de inicio.';
    END IF;

    UPDATE horario_veterinario
    SET dias_semana = p_dias_semana,
        hora_inicio = p_hora_inicio,
        hora_fin = p_hora_fin,
        id_veterinario = p_id_veterinario
    WHERE id_horario = p_id_horario;
END$$

DROP PROCEDURE IF EXISTS `sp_horario_veterinario_eliminar`$$
CREATE PROCEDURE `sp_horario_veterinario_eliminar`(IN p_id_horario INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM horario_veterinario WHERE id_horario = p_id_horario) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El horario no existe.';
    END IF;
    UPDATE horario_veterinario SET estado = 0 WHERE id_horario = p_id_horario;
END$$

DROP PROCEDURE IF EXISTS `sp_horario_veterinario_restaurar`$$
CREATE PROCEDURE `sp_horario_veterinario_restaurar`(IN p_id_horario INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM horario_veterinario WHERE id_horario = p_id_horario) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El horario no existe.';
    END IF;
    UPDATE horario_veterinario SET estado = 1 WHERE id_horario = p_id_horario;
END$$

-- ============================================================================
-- 19. AGENDA (bloqueos / ausencias de veterinario | bandera lógica: estado)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_agenda_listar`$$
CREATE PROCEDURE `sp_agenda_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT
        a.id_agenda,
        a.fecha_inicio,
        a.fecha_fin,
        a.motivo,
        a.estado,
        a.id_veterinario,
        CONCAT(e.nombre_empleado, ' ', e.apellido_empleado) AS nombre_veterinario
    FROM agenda a
    INNER JOIN veterinario v ON v.id_veterinario = a.id_veterinario
    INNER JOIN empleado e ON e.num_identidad_empleado = v.num_identidad_empleado
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR a.estado = 1
    ORDER BY a.fecha_inicio DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_agenda_listar_por_veterinario`$$
CREATE PROCEDURE `sp_agenda_listar_por_veterinario`(
    IN p_id_veterinario INT,
    IN p_incluir_inactivos TINYINT
)
BEGIN
    SELECT id_agenda, fecha_inicio, fecha_fin, motivo, estado, id_veterinario
    FROM agenda
    WHERE id_veterinario = p_id_veterinario
      AND (COALESCE(p_incluir_inactivos, 0) = 1 OR estado = 1)
    ORDER BY fecha_inicio DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_agenda_obtener_por_id`$$
CREATE PROCEDURE `sp_agenda_obtener_por_id`(IN p_id_agenda INT)
BEGIN
    SELECT id_agenda, fecha_inicio, fecha_fin, motivo, estado, id_veterinario
    FROM agenda
    WHERE id_agenda = p_id_agenda;
END$$

DROP PROCEDURE IF EXISTS `sp_agenda_insertar`$$
CREATE PROCEDURE `sp_agenda_insertar`(
    IN p_fecha_inicio DATETIME,
    IN p_fecha_fin DATETIME,
    IN p_motivo VARCHAR(200),
    IN p_id_veterinario INT,
    OUT p_id_generado INT
)
BEGIN
    IF p_fecha_inicio IS NULL OR p_fecha_fin IS NULL OR p_fecha_fin <= p_fecha_inicio THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha/hora de fin debe ser posterior al inicio.';
    END IF;
    IF TRIM(COALESCE(p_motivo, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El motivo de la agenda es obligatorio.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM veterinario WHERE id_veterinario = p_id_veterinario AND estado = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El veterinario no existe o está inactivo.';
    END IF;

    INSERT INTO agenda (fecha_inicio, fecha_fin, motivo, estado, id_veterinario)
    VALUES (p_fecha_inicio, p_fecha_fin, TRIM(p_motivo), 1, p_id_veterinario);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_agenda_actualizar`$$
CREATE PROCEDURE `sp_agenda_actualizar`(
    IN p_id_agenda INT,
    IN p_fecha_inicio DATETIME,
    IN p_fecha_fin DATETIME,
    IN p_motivo VARCHAR(200),
    IN p_id_veterinario INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM agenda WHERE id_agenda = p_id_agenda) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de agenda no existe.';
    END IF;
    IF p_fecha_inicio IS NULL OR p_fecha_fin IS NULL OR p_fecha_fin <= p_fecha_inicio THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha/hora de fin debe ser posterior al inicio.';
    END IF;
    IF TRIM(COALESCE(p_motivo, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El motivo de la agenda es obligatorio.';
    END IF;

    UPDATE agenda
    SET fecha_inicio = p_fecha_inicio,
        fecha_fin = p_fecha_fin,
        motivo = TRIM(p_motivo),
        id_veterinario = p_id_veterinario
    WHERE id_agenda = p_id_agenda;
END$$

DROP PROCEDURE IF EXISTS `sp_agenda_eliminar`$$
CREATE PROCEDURE `sp_agenda_eliminar`(IN p_id_agenda INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM agenda WHERE id_agenda = p_id_agenda) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de agenda no existe.';
    END IF;
    UPDATE agenda SET estado = 0 WHERE id_agenda = p_id_agenda;
END$$

DROP PROCEDURE IF EXISTS `sp_agenda_restaurar`$$
CREATE PROCEDURE `sp_agenda_restaurar`(IN p_id_agenda INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM agenda WHERE id_agenda = p_id_agenda) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de agenda no existe.';
    END IF;
    UPDATE agenda SET estado = 1 WHERE id_agenda = p_id_agenda;
END$$

-- ============================================================================
-- 20. CLIENTE (PK: num_identidad_cliente | bandera lógica nativa: activo)
-- ============================================================================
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
    ORDER BY nombre ASC, cliente_apellidos ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_cliente_obtener_por_id`$$
CREATE PROCEDURE `sp_cliente_obtener_por_id`(IN p_num_identidad_cliente VARCHAR(13))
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
    WHERE num_identidad_cliente = p_num_identidad_cliente;
END$$

DROP PROCEDURE IF EXISTS `sp_cliente_buscar`$$
CREATE PROCEDURE `sp_cliente_buscar`(
    IN p_termino VARCHAR(100),
    IN p_incluir_inactivos TINYINT
)
BEGIN
    DECLARE v_like VARCHAR(105);
    SET v_like = CONCAT('%', TRIM(COALESCE(p_termino, '')), '%');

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
    WHERE (COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1)
      AND (
          num_identidad_cliente LIKE v_like
          OR nombre LIKE v_like
          OR cliente_apellidos LIKE v_like
          OR telefono LIKE v_like
          OR COALESCE(correo_electronico, '') LIKE v_like
      )
    ORDER BY nombre ASC, cliente_apellidos ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_cliente_insertar`$$
CREATE PROCEDURE `sp_cliente_insertar`(
    IN p_num_identidad_cliente VARCHAR(13),
    IN p_nombre VARCHAR(45),
    IN p_cliente_apellidos VARCHAR(45),
    IN p_telefono VARCHAR(9),
    IN p_correo_electronico VARCHAR(45),
    IN p_direccion VARCHAR(200)
)
BEGIN
    IF TRIM(COALESCE(p_num_identidad_cliente, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El número de identidad del cliente es obligatorio.';
    END IF;
    IF TRIM(COALESCE(p_nombre, '')) = '' OR TRIM(COALESCE(p_cliente_apellidos, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre y los apellidos del cliente son obligatorios.';
    END IF;
    IF TRIM(COALESCE(p_telefono, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El teléfono del cliente es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM cliente WHERE num_identidad_cliente = TRIM(p_num_identidad_cliente)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe un cliente registrado con ese número de identidad.';
    END IF;

    INSERT INTO cliente (
        num_identidad_cliente, nombre, cliente_apellidos,
        telefono, correo_electronico, direccion, activo
    ) VALUES (
        TRIM(p_num_identidad_cliente), TRIM(p_nombre), TRIM(p_cliente_apellidos),
        TRIM(p_telefono), NULLIF(TRIM(p_correo_electronico), ''), NULLIF(TRIM(p_direccion), ''), 1
    );
END$$

DROP PROCEDURE IF EXISTS `sp_cliente_actualizar`$$
CREATE PROCEDURE `sp_cliente_actualizar`(
    IN p_num_identidad_cliente VARCHAR(13),
    IN p_nombre VARCHAR(45),
    IN p_cliente_apellidos VARCHAR(45),
    IN p_telefono VARCHAR(9),
    IN p_correo_electronico VARCHAR(45),
    IN p_direccion VARCHAR(200)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cliente WHERE num_identidad_cliente = p_num_identidad_cliente) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cliente no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre, '')) = '' OR TRIM(COALESCE(p_cliente_apellidos, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre y los apellidos del cliente son obligatorios.';
    END IF;
    IF TRIM(COALESCE(p_telefono, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El teléfono del cliente es obligatorio.';
    END IF;

    UPDATE cliente
    SET nombre = TRIM(p_nombre),
        cliente_apellidos = TRIM(p_cliente_apellidos),
        telefono = TRIM(p_telefono),
        correo_electronico = NULLIF(TRIM(p_correo_electronico), ''),
        direccion = NULLIF(TRIM(p_direccion), '')
    WHERE num_identidad_cliente = p_num_identidad_cliente;
END$$

DROP PROCEDURE IF EXISTS `sp_cliente_eliminar`$$
CREATE PROCEDURE `sp_cliente_eliminar`(IN p_num_identidad_cliente VARCHAR(13))
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cliente WHERE num_identidad_cliente = p_num_identidad_cliente) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cliente no existe.';
    END IF;
    UPDATE cliente SET activo = 0 WHERE num_identidad_cliente = p_num_identidad_cliente;
END$$

DROP PROCEDURE IF EXISTS `sp_cliente_restaurar`$$
CREATE PROCEDURE `sp_cliente_restaurar`(IN p_num_identidad_cliente VARCHAR(13))
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cliente WHERE num_identidad_cliente = p_num_identidad_cliente) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cliente no existe.';
    END IF;
    UPDATE cliente SET activo = 1 WHERE num_identidad_cliente = p_num_identidad_cliente;
END$$

-- ============================================================================
-- 21. PACIENTE (PK: codigo_paciente VARCHAR(7) | bandera lógica: activo)
-- ============================================================================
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
    ORDER BY p.fecha_registro DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_paciente_obtener_por_id`$$
CREATE PROCEDURE `sp_paciente_obtener_por_id`(IN p_codigo_paciente VARCHAR(7))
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
    WHERE p.codigo_paciente = p_codigo_paciente;
END$$

DROP PROCEDURE IF EXISTS `sp_paciente_listar_por_cliente`$$
CREATE PROCEDURE `sp_paciente_listar_por_cliente`(
    IN p_id_cliente VARCHAR(13),
    IN p_incluir_inactivos TINYINT
)
BEGIN
    SELECT
        p.codigo_paciente,
        p.nombre,
        p.apellido,
        p.fecha_nacimiento,
        p.peso_kg,
        p.activo,
        esp.nombre_especie,
        r.nombre_raza,
        s.nombre_sexo,
        ep.nombre_estado_paciente
    FROM paciente p
    INNER JOIN raza r ON r.id_raza = p.id_raza
    INNER JOIN especie esp ON esp.id_especie = r.id_especie
    INNER JOIN sexo s ON s.id_sexo = p.id_sexo
    INNER JOIN estado_paciente ep ON ep.id_estado_paciente = p.id_estado_paciente
    WHERE p.id_cliente = p_id_cliente
      AND (COALESCE(p_incluir_inactivos, 0) = 1 OR p.activo = 1)
    ORDER BY p.nombre ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_paciente_buscar`$$
CREATE PROCEDURE `sp_paciente_buscar`(
    IN p_termino VARCHAR(100),
    IN p_incluir_inactivos TINYINT
)
BEGIN
    DECLARE v_like VARCHAR(105);
    SET v_like = CONCAT('%', TRIM(COALESCE(p_termino, '')), '%');

    SELECT
        p.codigo_paciente,
        p.nombre,
        p.apellido,
        p.fecha_nacimiento,
        p.peso_kg,
        p.activo,
        p.id_cliente,
        CONCAT(c.nombre, ' ', c.cliente_apellidos) AS nombre_cliente,
        esp.nombre_especie,
        r.nombre_raza,
        s.nombre_sexo,
        ep.nombre_estado_paciente
    FROM paciente p
    INNER JOIN cliente c ON c.num_identidad_cliente = p.id_cliente
    INNER JOIN raza r ON r.id_raza = p.id_raza
    INNER JOIN especie esp ON esp.id_especie = r.id_especie
    INNER JOIN sexo s ON s.id_sexo = p.id_sexo
    INNER JOIN estado_paciente ep ON ep.id_estado_paciente = p.id_estado_paciente
    WHERE (COALESCE(p_incluir_inactivos, 0) = 1 OR p.activo = 1)
      AND (
          p.codigo_paciente LIKE v_like
          OR p.nombre LIKE v_like
          OR COALESCE(p.apellido, '') LIKE v_like
          OR c.num_identidad_cliente LIKE v_like
          OR c.nombre LIKE v_like
          OR c.cliente_apellidos LIKE v_like
          OR esp.nombre_especie LIKE v_like
          OR r.nombre_raza LIKE v_like
      )
    ORDER BY p.nombre ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_paciente_insertar`$$
CREATE PROCEDURE `sp_paciente_insertar`(
    IN p_codigo_paciente VARCHAR(7),
    IN p_nombre VARCHAR(30),
    IN p_apellido VARCHAR(30),
    IN p_fecha_nacimiento DATE,
    IN p_peso_kg DECIMAL(5,2),
    IN p_nacimiento_estimado TINYINT,
    IN p_descripcion VARCHAR(100),
    IN p_id_cliente VARCHAR(13),
    IN p_id_raza INT,
    IN p_id_sexo INT,
    IN p_id_color INT,
    IN p_id_estado_esterilizacion INT,
    IN p_id_estado_paciente INT,
    OUT p_codigo_generado VARCHAR(7)
)
BEGIN
    DECLARE v_codigo VARCHAR(7);
    DECLARE v_siguiente INT;

    IF TRIM(COALESCE(p_nombre, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del paciente es obligatorio.';
    END IF;
    IF p_fecha_nacimiento IS NOT NULL AND p_fecha_nacimiento > CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de nacimiento del paciente no puede ser futura.';
    END IF;
    IF p_peso_kg IS NOT NULL AND p_peso_kg < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El peso del paciente no puede ser negativo.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM cliente WHERE num_identidad_cliente = p_id_cliente AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cliente propietario no existe o está inactivo.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM raza WHERE id_raza = p_id_raza AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La raza seleccionada no existe o está inactiva.';
    END IF;

    -- Si no se envía código, generar automáticamente PAC0001..PAC9999
    IF TRIM(COALESCE(p_codigo_paciente, '')) = '' THEN
        SELECT COALESCE(MAX(CAST(SUBSTRING(codigo_paciente, 4) AS UNSIGNED)), 0) + 1
        INTO v_siguiente
        FROM paciente
        WHERE codigo_paciente REGEXP '^PAC[0-9]{4}$';

        SET v_codigo = CONCAT('PAC', LPAD(v_siguiente, 4, '0'));
    ELSE
        SET v_codigo = UPPER(TRIM(p_codigo_paciente));
        IF EXISTS (SELECT 1 FROM paciente WHERE codigo_paciente = v_codigo) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe un paciente con ese código.';
        END IF;
    END IF;

    INSERT INTO paciente (
        codigo_paciente, nombre, apellido, fecha_nacimiento, peso_kg,
        nacimiento_estimado, descripcion, id_cliente, id_raza, id_sexo,
        id_color, id_estado_esterilizacion, id_estado_paciente, activo
    ) VALUES (
        v_codigo, TRIM(p_nombre), NULLIF(TRIM(p_apellido), ''), p_fecha_nacimiento, p_peso_kg,
        IF(COALESCE(p_nacimiento_estimado, 0) = 0, 0, 1), NULLIF(TRIM(p_descripcion), ''),
        p_id_cliente, p_id_raza, p_id_sexo, p_id_color, p_id_estado_esterilizacion,
        p_id_estado_paciente, 1
    );

    SET p_codigo_generado = v_codigo;
END$$

DROP PROCEDURE IF EXISTS `sp_paciente_actualizar`$$
CREATE PROCEDURE `sp_paciente_actualizar`(
    IN p_codigo_paciente VARCHAR(7),
    IN p_nombre VARCHAR(30),
    IN p_apellido VARCHAR(30),
    IN p_fecha_nacimiento DATE,
    IN p_peso_kg DECIMAL(5,2),
    IN p_nacimiento_estimado TINYINT,
    IN p_descripcion VARCHAR(100),
    IN p_id_cliente VARCHAR(13),
    IN p_id_raza INT,
    IN p_id_sexo INT,
    IN p_id_color INT,
    IN p_id_estado_esterilizacion INT,
    IN p_id_estado_paciente INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM paciente WHERE codigo_paciente = p_codigo_paciente) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El paciente no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del paciente es obligatorio.';
    END IF;
    IF p_fecha_nacimiento IS NOT NULL AND p_fecha_nacimiento > CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de nacimiento del paciente no puede ser futura.';
    END IF;
    IF p_peso_kg IS NOT NULL AND p_peso_kg < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El peso del paciente no puede ser negativo.';
    END IF;

    UPDATE paciente
    SET nombre = TRIM(p_nombre),
        apellido = NULLIF(TRIM(p_apellido), ''),
        fecha_nacimiento = p_fecha_nacimiento,
        peso_kg = p_peso_kg,
        nacimiento_estimado = IF(COALESCE(p_nacimiento_estimado, 0) = 0, 0, 1),
        descripcion = NULLIF(TRIM(p_descripcion), ''),
        id_cliente = p_id_cliente,
        id_raza = p_id_raza,
        id_sexo = p_id_sexo,
        id_color = p_id_color,
        id_estado_esterilizacion = p_id_estado_esterilizacion,
        id_estado_paciente = p_id_estado_paciente
    WHERE codigo_paciente = p_codigo_paciente;
END$$

DROP PROCEDURE IF EXISTS `sp_paciente_eliminar`$$
CREATE PROCEDURE `sp_paciente_eliminar`(IN p_codigo_paciente VARCHAR(7))
BEGIN
    IF NOT EXISTS (SELECT 1 FROM paciente WHERE codigo_paciente = p_codigo_paciente) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El paciente no existe.';
    END IF;
    UPDATE paciente SET activo = 0 WHERE codigo_paciente = p_codigo_paciente;
END$$

DROP PROCEDURE IF EXISTS `sp_paciente_restaurar`$$
CREATE PROCEDURE `sp_paciente_restaurar`(IN p_codigo_paciente VARCHAR(7))
BEGIN
    IF NOT EXISTS (SELECT 1 FROM paciente WHERE codigo_paciente = p_codigo_paciente) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El paciente no existe.';
    END IF;
    UPDATE paciente SET activo = 1 WHERE codigo_paciente = p_codigo_paciente;
END$$

DELIMITER ;
