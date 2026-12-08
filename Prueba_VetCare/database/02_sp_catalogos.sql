-- ============================================================================
-- VetCare - 02: Procedimientos Almacenados de Catálogos (14 tablas)
-- Motor: MySQL 8.0+ | Esquema: vetcare
-- Patrón uniforme: listar, obtener_por_id, insertar, actualizar, eliminar (lógico), restaurar
-- ============================================================================

USE `vetcare`;

DELIMITER $$

-- ============================================================================
-- 1. ROL (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_rol_listar`$$
CREATE PROCEDURE `sp_rol_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_rol, nombre, descripcion_rol, activo
    FROM rol
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY nombre ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_rol_obtener_por_id`$$
CREATE PROCEDURE `sp_rol_obtener_por_id`(IN p_id_rol INT)
BEGIN
    SELECT id_rol, nombre, descripcion_rol, activo
    FROM rol
    WHERE id_rol = p_id_rol;
END$$

DROP PROCEDURE IF EXISTS `sp_rol_insertar`$$
CREATE PROCEDURE `sp_rol_insertar`(
    IN p_nombre VARCHAR(50),
    IN p_descripcion_rol VARCHAR(255),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del rol es obligatorio.';
    END IF;
    IF TRIM(COALESCE(p_descripcion_rol, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La descripción del rol es obligatoria.';
    END IF;
    IF EXISTS (SELECT 1 FROM rol WHERE nombre = TRIM(p_nombre)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe un rol con ese nombre.';
    END IF;

    INSERT INTO rol (nombre, descripcion_rol, activo)
    VALUES (TRIM(p_nombre), TRIM(p_descripcion_rol), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_rol_actualizar`$$
CREATE PROCEDURE `sp_rol_actualizar`(
    IN p_id_rol INT,
    IN p_nombre VARCHAR(50),
    IN p_descripcion_rol VARCHAR(255)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM rol WHERE id_rol = p_id_rol) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El rol especificado no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del rol es obligatorio.';
    END IF;
    IF TRIM(COALESCE(p_descripcion_rol, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La descripción del rol es obligatoria.';
    END IF;
    IF EXISTS (SELECT 1 FROM rol WHERE nombre = TRIM(p_nombre) AND id_rol <> p_id_rol) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otro rol con ese nombre.';
    END IF;

    UPDATE rol
    SET nombre = TRIM(p_nombre),
        descripcion_rol = TRIM(p_descripcion_rol)
    WHERE id_rol = p_id_rol;
END$$

DROP PROCEDURE IF EXISTS `sp_rol_eliminar`$$
CREATE PROCEDURE `sp_rol_eliminar`(IN p_id_rol INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM rol WHERE id_rol = p_id_rol) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El rol especificado no existe.';
    END IF;
    UPDATE rol SET activo = 0 WHERE id_rol = p_id_rol;
END$$

DROP PROCEDURE IF EXISTS `sp_rol_restaurar`$$
CREATE PROCEDURE `sp_rol_restaurar`(IN p_id_rol INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM rol WHERE id_rol = p_id_rol) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El rol especificado no existe.';
    END IF;
    UPDATE rol SET activo = 1 WHERE id_rol = p_id_rol;
END$$

-- ============================================================================
-- 2. TIPO_EMPLEADO (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_tipo_empleado_listar`$$
CREATE PROCEDURE `sp_tipo_empleado_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_tipo_empleado, nombre_tipo_empleado, activo
    FROM tipo_empleado
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY nombre_tipo_empleado ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_tipo_empleado_obtener_por_id`$$
CREATE PROCEDURE `sp_tipo_empleado_obtener_por_id`(IN p_id_tipo_empleado INT)
BEGIN
    SELECT id_tipo_empleado, nombre_tipo_empleado, activo
    FROM tipo_empleado
    WHERE id_tipo_empleado = p_id_tipo_empleado;
END$$

DROP PROCEDURE IF EXISTS `sp_tipo_empleado_insertar`$$
CREATE PROCEDURE `sp_tipo_empleado_insertar`(
    IN p_nombre_tipo_empleado VARCHAR(50),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_tipo_empleado, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del tipo de empleado es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM tipo_empleado WHERE nombre_tipo_empleado = TRIM(p_nombre_tipo_empleado)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe un tipo de empleado con ese nombre.';
    END IF;

    INSERT INTO tipo_empleado (nombre_tipo_empleado, activo)
    VALUES (TRIM(p_nombre_tipo_empleado), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_tipo_empleado_actualizar`$$
CREATE PROCEDURE `sp_tipo_empleado_actualizar`(
    IN p_id_tipo_empleado INT,
    IN p_nombre_tipo_empleado VARCHAR(50)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM tipo_empleado WHERE id_tipo_empleado = p_id_tipo_empleado) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo de empleado no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_tipo_empleado, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del tipo de empleado es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM tipo_empleado WHERE nombre_tipo_empleado = TRIM(p_nombre_tipo_empleado) AND id_tipo_empleado <> p_id_tipo_empleado) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otro tipo de empleado con ese nombre.';
    END IF;

    UPDATE tipo_empleado
    SET nombre_tipo_empleado = TRIM(p_nombre_tipo_empleado)
    WHERE id_tipo_empleado = p_id_tipo_empleado;
END$$

DROP PROCEDURE IF EXISTS `sp_tipo_empleado_eliminar`$$
CREATE PROCEDURE `sp_tipo_empleado_eliminar`(IN p_id_tipo_empleado INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM tipo_empleado WHERE id_tipo_empleado = p_id_tipo_empleado) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo de empleado no existe.';
    END IF;
    UPDATE tipo_empleado SET activo = 0 WHERE id_tipo_empleado = p_id_tipo_empleado;
END$$

DROP PROCEDURE IF EXISTS `sp_tipo_empleado_restaurar`$$
CREATE PROCEDURE `sp_tipo_empleado_restaurar`(IN p_id_tipo_empleado INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM tipo_empleado WHERE id_tipo_empleado = p_id_tipo_empleado) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo de empleado no existe.';
    END IF;
    UPDATE tipo_empleado SET activo = 1 WHERE id_tipo_empleado = p_id_tipo_empleado;
END$$

-- ============================================================================
-- 3. ESPECIALIDAD (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_especialidad_listar`$$
CREATE PROCEDURE `sp_especialidad_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_especialidad, nombre_especialidad, descripcion_especialidad, activo
    FROM especialidad
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY nombre_especialidad ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_especialidad_obtener_por_id`$$
CREATE PROCEDURE `sp_especialidad_obtener_por_id`(IN p_id_especialidad INT)
BEGIN
    SELECT id_especialidad, nombre_especialidad, descripcion_especialidad, activo
    FROM especialidad
    WHERE id_especialidad = p_id_especialidad;
END$$

DROP PROCEDURE IF EXISTS `sp_especialidad_insertar`$$
CREATE PROCEDURE `sp_especialidad_insertar`(
    IN p_nombre_especialidad VARCHAR(45),
    IN p_descripcion_especialidad VARCHAR(200),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_especialidad, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la especialidad es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM especialidad WHERE nombre_especialidad = TRIM(p_nombre_especialidad)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe una especialidad con ese nombre.';
    END IF;

    INSERT INTO especialidad (nombre_especialidad, descripcion_especialidad, activo)
    VALUES (TRIM(p_nombre_especialidad), NULLIF(TRIM(p_descripcion_especialidad), ''), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_especialidad_actualizar`$$
CREATE PROCEDURE `sp_especialidad_actualizar`(
    IN p_id_especialidad INT,
    IN p_nombre_especialidad VARCHAR(45),
    IN p_descripcion_especialidad VARCHAR(200)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM especialidad WHERE id_especialidad = p_id_especialidad) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La especialidad no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_especialidad, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la especialidad es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM especialidad WHERE nombre_especialidad = TRIM(p_nombre_especialidad) AND id_especialidad <> p_id_especialidad) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otra especialidad con ese nombre.';
    END IF;

    UPDATE especialidad
    SET nombre_especialidad = TRIM(p_nombre_especialidad),
        descripcion_especialidad = NULLIF(TRIM(p_descripcion_especialidad), '')
    WHERE id_especialidad = p_id_especialidad;
END$$

DROP PROCEDURE IF EXISTS `sp_especialidad_eliminar`$$
CREATE PROCEDURE `sp_especialidad_eliminar`(IN p_id_especialidad INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM especialidad WHERE id_especialidad = p_id_especialidad) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La especialidad no existe.';
    END IF;
    UPDATE especialidad SET activo = 0 WHERE id_especialidad = p_id_especialidad;
END$$

DROP PROCEDURE IF EXISTS `sp_especialidad_restaurar`$$
CREATE PROCEDURE `sp_especialidad_restaurar`(IN p_id_especialidad INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM especialidad WHERE id_especialidad = p_id_especialidad) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La especialidad no existe.';
    END IF;
    UPDATE especialidad SET activo = 1 WHERE id_especialidad = p_id_especialidad;
END$$

-- ============================================================================
-- 4. ESPECIE (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_especie_listar`$$
CREATE PROCEDURE `sp_especie_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_especie, nombre_especie, activo
    FROM especie
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY nombre_especie ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_especie_obtener_por_id`$$
CREATE PROCEDURE `sp_especie_obtener_por_id`(IN p_id_especie INT)
BEGIN
    SELECT id_especie, nombre_especie, activo
    FROM especie
    WHERE id_especie = p_id_especie;
END$$

DROP PROCEDURE IF EXISTS `sp_especie_insertar`$$
CREATE PROCEDURE `sp_especie_insertar`(
    IN p_nombre_especie VARCHAR(50),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_especie, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la especie es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM especie WHERE nombre_especie = TRIM(p_nombre_especie)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe una especie con ese nombre.';
    END IF;

    INSERT INTO especie (nombre_especie, activo)
    VALUES (TRIM(p_nombre_especie), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_especie_actualizar`$$
CREATE PROCEDURE `sp_especie_actualizar`(
    IN p_id_especie INT,
    IN p_nombre_especie VARCHAR(50)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM especie WHERE id_especie = p_id_especie) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La especie no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_especie, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la especie es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM especie WHERE nombre_especie = TRIM(p_nombre_especie) AND id_especie <> p_id_especie) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otra especie con ese nombre.';
    END IF;

    UPDATE especie
    SET nombre_especie = TRIM(p_nombre_especie)
    WHERE id_especie = p_id_especie;
END$$

DROP PROCEDURE IF EXISTS `sp_especie_eliminar`$$
CREATE PROCEDURE `sp_especie_eliminar`(IN p_id_especie INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM especie WHERE id_especie = p_id_especie) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La especie no existe.';
    END IF;
    UPDATE especie SET activo = 0 WHERE id_especie = p_id_especie;
END$$

DROP PROCEDURE IF EXISTS `sp_especie_restaurar`$$
CREATE PROCEDURE `sp_especie_restaurar`(IN p_id_especie INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM especie WHERE id_especie = p_id_especie) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La especie no existe.';
    END IF;
    UPDATE especie SET activo = 1 WHERE id_especie = p_id_especie;
END$$

-- ============================================================================
-- 5. RAZA (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_raza_listar`$$
CREATE PROCEDURE `sp_raza_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT r.id_raza, r.nombre_raza, r.id_especie, e.nombre_especie, r.activo
    FROM raza r
    INNER JOIN especie e ON e.id_especie = r.id_especie
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR r.activo = 1
    ORDER BY e.nombre_especie ASC, r.nombre_raza ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_raza_listar_por_especie`$$
CREATE PROCEDURE `sp_raza_listar_por_especie`(
    IN p_id_especie INT,
    IN p_incluir_inactivos TINYINT
)
BEGIN
    SELECT r.id_raza, r.nombre_raza, r.id_especie, e.nombre_especie, r.activo
    FROM raza r
    INNER JOIN especie e ON e.id_especie = r.id_especie
    WHERE r.id_especie = p_id_especie
      AND (COALESCE(p_incluir_inactivos, 0) = 1 OR r.activo = 1)
    ORDER BY r.nombre_raza ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_raza_obtener_por_id`$$
CREATE PROCEDURE `sp_raza_obtener_por_id`(IN p_id_raza INT)
BEGIN
    SELECT r.id_raza, r.nombre_raza, r.id_especie, e.nombre_especie, r.activo
    FROM raza r
    INNER JOIN especie e ON e.id_especie = r.id_especie
    WHERE r.id_raza = p_id_raza;
END$$

DROP PROCEDURE IF EXISTS `sp_raza_insertar`$$
CREATE PROCEDURE `sp_raza_insertar`(
    IN p_nombre_raza VARCHAR(30),
    IN p_id_especie INT,
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_raza, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la raza es obligatorio.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM especie WHERE id_especie = p_id_especie AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La especie seleccionada no existe o está inactiva.';
    END IF;
    IF EXISTS (SELECT 1 FROM raza WHERE nombre_raza = TRIM(p_nombre_raza) AND id_especie = p_id_especie) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe esa raza registrada para la especie seleccionada.';
    END IF;

    INSERT INTO raza (nombre_raza, id_especie, activo)
    VALUES (TRIM(p_nombre_raza), p_id_especie, 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_raza_actualizar`$$
CREATE PROCEDURE `sp_raza_actualizar`(
    IN p_id_raza INT,
    IN p_nombre_raza VARCHAR(30),
    IN p_id_especie INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM raza WHERE id_raza = p_id_raza) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La raza no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_raza, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la raza es obligatorio.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM especie WHERE id_especie = p_id_especie) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La especie seleccionada no existe.';
    END IF;
    IF EXISTS (SELECT 1 FROM raza WHERE nombre_raza = TRIM(p_nombre_raza) AND id_especie = p_id_especie AND id_raza <> p_id_raza) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otra raza con ese nombre en la misma especie.';
    END IF;

    UPDATE raza
    SET nombre_raza = TRIM(p_nombre_raza),
        id_especie = p_id_especie
    WHERE id_raza = p_id_raza;
END$$

DROP PROCEDURE IF EXISTS `sp_raza_eliminar`$$
CREATE PROCEDURE `sp_raza_eliminar`(IN p_id_raza INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM raza WHERE id_raza = p_id_raza) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La raza no existe.';
    END IF;
    UPDATE raza SET activo = 0 WHERE id_raza = p_id_raza;
END$$

DROP PROCEDURE IF EXISTS `sp_raza_restaurar`$$
CREATE PROCEDURE `sp_raza_restaurar`(IN p_id_raza INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM raza WHERE id_raza = p_id_raza) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La raza no existe.';
    END IF;
    UPDATE raza SET activo = 1 WHERE id_raza = p_id_raza;
END$$

-- ============================================================================
-- 6. SEXO (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_sexo_listar`$$
CREATE PROCEDURE `sp_sexo_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_sexo, nombre_sexo, activo
    FROM sexo
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY nombre_sexo ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_sexo_obtener_por_id`$$
CREATE PROCEDURE `sp_sexo_obtener_por_id`(IN p_id_sexo INT)
BEGIN
    SELECT id_sexo, nombre_sexo, activo
    FROM sexo
    WHERE id_sexo = p_id_sexo;
END$$

DROP PROCEDURE IF EXISTS `sp_sexo_insertar`$$
CREATE PROCEDURE `sp_sexo_insertar`(
    IN p_nombre_sexo VARCHAR(15),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_sexo, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del sexo es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM sexo WHERE nombre_sexo = TRIM(p_nombre_sexo)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe ese sexo registrado.';
    END IF;

    INSERT INTO sexo (nombre_sexo, activo)
    VALUES (TRIM(p_nombre_sexo), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_sexo_actualizar`$$
CREATE PROCEDURE `sp_sexo_actualizar`(
    IN p_id_sexo INT,
    IN p_nombre_sexo VARCHAR(15)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM sexo WHERE id_sexo = p_id_sexo) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de sexo no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_sexo, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del sexo es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM sexo WHERE nombre_sexo = TRIM(p_nombre_sexo) AND id_sexo <> p_id_sexo) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otro registro de sexo con ese nombre.';
    END IF;

    UPDATE sexo
    SET nombre_sexo = TRIM(p_nombre_sexo)
    WHERE id_sexo = p_id_sexo;
END$$

DROP PROCEDURE IF EXISTS `sp_sexo_eliminar`$$
CREATE PROCEDURE `sp_sexo_eliminar`(IN p_id_sexo INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM sexo WHERE id_sexo = p_id_sexo) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de sexo no existe.';
    END IF;
    UPDATE sexo SET activo = 0 WHERE id_sexo = p_id_sexo;
END$$

DROP PROCEDURE IF EXISTS `sp_sexo_restaurar`$$
CREATE PROCEDURE `sp_sexo_restaurar`(IN p_id_sexo INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM sexo WHERE id_sexo = p_id_sexo) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro de sexo no existe.';
    END IF;
    UPDATE sexo SET activo = 1 WHERE id_sexo = p_id_sexo;
END$$

-- ============================================================================
-- 7. COLOR (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_color_listar`$$
CREATE PROCEDURE `sp_color_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_color, nombre_color, activo
    FROM color
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY nombre_color ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_color_obtener_por_id`$$
CREATE PROCEDURE `sp_color_obtener_por_id`(IN p_id_color INT)
BEGIN
    SELECT id_color, nombre_color, activo
    FROM color
    WHERE id_color = p_id_color;
END$$

DROP PROCEDURE IF EXISTS `sp_color_insertar`$$
CREATE PROCEDURE `sp_color_insertar`(
    IN p_nombre_color VARCHAR(30),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_color, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del color es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM color WHERE nombre_color = TRIM(p_nombre_color)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe un color con ese nombre.';
    END IF;

    INSERT INTO color (nombre_color, activo)
    VALUES (TRIM(p_nombre_color), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_color_actualizar`$$
CREATE PROCEDURE `sp_color_actualizar`(
    IN p_id_color INT,
    IN p_nombre_color VARCHAR(30)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM color WHERE id_color = p_id_color) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El color no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_color, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del color es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM color WHERE nombre_color = TRIM(p_nombre_color) AND id_color <> p_id_color) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otro color con ese nombre.';
    END IF;

    UPDATE color
    SET nombre_color = TRIM(p_nombre_color)
    WHERE id_color = p_id_color;
END$$

DROP PROCEDURE IF EXISTS `sp_color_eliminar`$$
CREATE PROCEDURE `sp_color_eliminar`(IN p_id_color INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM color WHERE id_color = p_id_color) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El color no existe.';
    END IF;
    UPDATE color SET activo = 0 WHERE id_color = p_id_color;
END$$

DROP PROCEDURE IF EXISTS `sp_color_restaurar`$$
CREATE PROCEDURE `sp_color_restaurar`(IN p_id_color INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM color WHERE id_color = p_id_color) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El color no existe.';
    END IF;
    UPDATE color SET activo = 1 WHERE id_color = p_id_color;
END$$

-- ============================================================================
-- 8. ESTADO_ESTERILIZACION (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_estado_esterilizacion_listar`$$
CREATE PROCEDURE `sp_estado_esterilizacion_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_estado_esterilizacion, nombre_estado_esterilizacion, activo
    FROM estado_esterilizacion
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY nombre_estado_esterilizacion ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_esterilizacion_obtener_por_id`$$
CREATE PROCEDURE `sp_estado_esterilizacion_obtener_por_id`(IN p_id_estado_esterilizacion INT)
BEGIN
    SELECT id_estado_esterilizacion, nombre_estado_esterilizacion, activo
    FROM estado_esterilizacion
    WHERE id_estado_esterilizacion = p_id_estado_esterilizacion;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_esterilizacion_insertar`$$
CREATE PROCEDURE `sp_estado_esterilizacion_insertar`(
    IN p_nombre_estado_esterilizacion VARCHAR(20),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_estado_esterilizacion, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del estado de esterilización es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM estado_esterilizacion WHERE nombre_estado_esterilizacion = TRIM(p_nombre_estado_esterilizacion)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe ese estado de esterilización.';
    END IF;

    INSERT INTO estado_esterilizacion (nombre_estado_esterilizacion, activo)
    VALUES (TRIM(p_nombre_estado_esterilizacion), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_estado_esterilizacion_actualizar`$$
CREATE PROCEDURE `sp_estado_esterilizacion_actualizar`(
    IN p_id_estado_esterilizacion INT,
    IN p_nombre_estado_esterilizacion VARCHAR(20)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM estado_esterilizacion WHERE id_estado_esterilizacion = p_id_estado_esterilizacion) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de esterilización no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_estado_esterilizacion, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del estado de esterilización es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM estado_esterilizacion WHERE nombre_estado_esterilizacion = TRIM(p_nombre_estado_esterilizacion) AND id_estado_esterilizacion <> p_id_estado_esterilizacion) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otro estado de esterilización con ese nombre.';
    END IF;

    UPDATE estado_esterilizacion
    SET nombre_estado_esterilizacion = TRIM(p_nombre_estado_esterilizacion)
    WHERE id_estado_esterilizacion = p_id_estado_esterilizacion;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_esterilizacion_eliminar`$$
CREATE PROCEDURE `sp_estado_esterilizacion_eliminar`(IN p_id_estado_esterilizacion INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM estado_esterilizacion WHERE id_estado_esterilizacion = p_id_estado_esterilizacion) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de esterilización no existe.';
    END IF;
    UPDATE estado_esterilizacion SET activo = 0 WHERE id_estado_esterilizacion = p_id_estado_esterilizacion;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_esterilizacion_restaurar`$$
CREATE PROCEDURE `sp_estado_esterilizacion_restaurar`(IN p_id_estado_esterilizacion INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM estado_esterilizacion WHERE id_estado_esterilizacion = p_id_estado_esterilizacion) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de esterilización no existe.';
    END IF;
    UPDATE estado_esterilizacion SET activo = 1 WHERE id_estado_esterilizacion = p_id_estado_esterilizacion;
END$$

-- ============================================================================
-- 9. ESTADO_PACIENTE (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_estado_paciente_listar`$$
CREATE PROCEDURE `sp_estado_paciente_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_estado_paciente, nombre_estado_paciente, activo
    FROM estado_paciente
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY nombre_estado_paciente ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_paciente_obtener_por_id`$$
CREATE PROCEDURE `sp_estado_paciente_obtener_por_id`(IN p_id_estado_paciente INT)
BEGIN
    SELECT id_estado_paciente, nombre_estado_paciente, activo
    FROM estado_paciente
    WHERE id_estado_paciente = p_id_estado_paciente;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_paciente_insertar`$$
CREATE PROCEDURE `sp_estado_paciente_insertar`(
    IN p_nombre_estado_paciente VARCHAR(20),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_estado_paciente, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del estado de paciente es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM estado_paciente WHERE nombre_estado_paciente = TRIM(p_nombre_estado_paciente)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe ese estado de paciente.';
    END IF;

    INSERT INTO estado_paciente (nombre_estado_paciente, activo)
    VALUES (TRIM(p_nombre_estado_paciente), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_estado_paciente_actualizar`$$
CREATE PROCEDURE `sp_estado_paciente_actualizar`(
    IN p_id_estado_paciente INT,
    IN p_nombre_estado_paciente VARCHAR(20)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM estado_paciente WHERE id_estado_paciente = p_id_estado_paciente) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de paciente no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_estado_paciente, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del estado de paciente es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM estado_paciente WHERE nombre_estado_paciente = TRIM(p_nombre_estado_paciente) AND id_estado_paciente <> p_id_estado_paciente) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otro estado de paciente con ese nombre.';
    END IF;

    UPDATE estado_paciente
    SET nombre_estado_paciente = TRIM(p_nombre_estado_paciente)
    WHERE id_estado_paciente = p_id_estado_paciente;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_paciente_eliminar`$$
CREATE PROCEDURE `sp_estado_paciente_eliminar`(IN p_id_estado_paciente INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM estado_paciente WHERE id_estado_paciente = p_id_estado_paciente) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de paciente no existe.';
    END IF;
    UPDATE estado_paciente SET activo = 0 WHERE id_estado_paciente = p_id_estado_paciente;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_paciente_restaurar`$$
CREATE PROCEDURE `sp_estado_paciente_restaurar`(IN p_id_estado_paciente INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM estado_paciente WHERE id_estado_paciente = p_id_estado_paciente) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de paciente no existe.';
    END IF;
    UPDATE estado_paciente SET activo = 1 WHERE id_estado_paciente = p_id_estado_paciente;
END$$

-- ============================================================================
-- 10. ESTADO_CITA (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_estado_cita_listar`$$
CREATE PROCEDURE `sp_estado_cita_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_estado_cita, nombre_estado, bloquea_horario, activo
    FROM estado_cita
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY nombre_estado ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_cita_obtener_por_id`$$
CREATE PROCEDURE `sp_estado_cita_obtener_por_id`(IN p_id_estado_cita INT)
BEGIN
    SELECT id_estado_cita, nombre_estado, bloquea_horario, activo
    FROM estado_cita
    WHERE id_estado_cita = p_id_estado_cita;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_cita_insertar`$$
CREATE PROCEDURE `sp_estado_cita_insertar`(
    IN p_nombre_estado VARCHAR(15),
    IN p_bloquea_horario TINYINT,
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_estado, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del estado de cita es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM estado_cita WHERE nombre_estado = TRIM(p_nombre_estado)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe ese estado de cita.';
    END IF;

    INSERT INTO estado_cita (nombre_estado, bloquea_horario, activo)
    VALUES (TRIM(p_nombre_estado), IF(COALESCE(p_bloquea_horario, 1) = 0, 0, 1), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_estado_cita_actualizar`$$
CREATE PROCEDURE `sp_estado_cita_actualizar`(
    IN p_id_estado_cita INT,
    IN p_nombre_estado VARCHAR(15),
    IN p_bloquea_horario TINYINT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM estado_cita WHERE id_estado_cita = p_id_estado_cita) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de cita no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_estado, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del estado de cita es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM estado_cita WHERE nombre_estado = TRIM(p_nombre_estado) AND id_estado_cita <> p_id_estado_cita) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otro estado de cita con ese nombre.';
    END IF;

    UPDATE estado_cita
    SET nombre_estado = TRIM(p_nombre_estado),
        bloquea_horario = IF(COALESCE(p_bloquea_horario, bloquea_horario) = 0, 0, 1)
    WHERE id_estado_cita = p_id_estado_cita;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_cita_eliminar`$$
CREATE PROCEDURE `sp_estado_cita_eliminar`(IN p_id_estado_cita INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM estado_cita WHERE id_estado_cita = p_id_estado_cita) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de cita no existe.';
    END IF;
    UPDATE estado_cita SET activo = 0 WHERE id_estado_cita = p_id_estado_cita;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_cita_restaurar`$$
CREATE PROCEDURE `sp_estado_cita_restaurar`(IN p_id_estado_cita INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM estado_cita WHERE id_estado_cita = p_id_estado_cita) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de cita no existe.';
    END IF;
    UPDATE estado_cita SET activo = 1 WHERE id_estado_cita = p_id_estado_cita;
END$$

-- ============================================================================
-- 11. METODO_PAGO (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_metodo_pago_listar`$$
CREATE PROCEDURE `sp_metodo_pago_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_metodo_pago, nombre_metodo, activo
    FROM metodo_pago
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY nombre_metodo ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_metodo_pago_obtener_por_id`$$
CREATE PROCEDURE `sp_metodo_pago_obtener_por_id`(IN p_id_metodo_pago INT)
BEGIN
    SELECT id_metodo_pago, nombre_metodo, activo
    FROM metodo_pago
    WHERE id_metodo_pago = p_id_metodo_pago;
END$$

DROP PROCEDURE IF EXISTS `sp_metodo_pago_insertar`$$
CREATE PROCEDURE `sp_metodo_pago_insertar`(
    IN p_nombre_metodo VARCHAR(50),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_metodo, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del método de pago es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM metodo_pago WHERE nombre_metodo = TRIM(p_nombre_metodo)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe ese método de pago.';
    END IF;

    INSERT INTO metodo_pago (nombre_metodo, activo)
    VALUES (TRIM(p_nombre_metodo), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_metodo_pago_actualizar`$$
CREATE PROCEDURE `sp_metodo_pago_actualizar`(
    IN p_id_metodo_pago INT,
    IN p_nombre_metodo VARCHAR(50)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM metodo_pago WHERE id_metodo_pago = p_id_metodo_pago) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El método de pago no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_metodo, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del método de pago es obligatorio.';
    END IF;
    IF EXISTS (SELECT 1 FROM metodo_pago WHERE nombre_metodo = TRIM(p_nombre_metodo) AND id_metodo_pago <> p_id_metodo_pago) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otro método de pago con ese nombre.';
    END IF;

    UPDATE metodo_pago
    SET nombre_metodo = TRIM(p_nombre_metodo)
    WHERE id_metodo_pago = p_id_metodo_pago;
END$$

DROP PROCEDURE IF EXISTS `sp_metodo_pago_eliminar`$$
CREATE PROCEDURE `sp_metodo_pago_eliminar`(IN p_id_metodo_pago INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM metodo_pago WHERE id_metodo_pago = p_id_metodo_pago) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El método de pago no existe.';
    END IF;
    UPDATE metodo_pago SET activo = 0 WHERE id_metodo_pago = p_id_metodo_pago;
END$$

DROP PROCEDURE IF EXISTS `sp_metodo_pago_restaurar`$$
CREATE PROCEDURE `sp_metodo_pago_restaurar`(IN p_id_metodo_pago INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM metodo_pago WHERE id_metodo_pago = p_id_metodo_pago) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El método de pago no existe.';
    END IF;
    UPDATE metodo_pago SET activo = 1 WHERE id_metodo_pago = p_id_metodo_pago;
END$$

-- ============================================================================
-- 12. ESTADO_FACTURA (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_estado_factura_listar`$$
CREATE PROCEDURE `sp_estado_factura_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_estado_factura, descripcion_estado, activo
    FROM estado_factura
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY descripcion_estado ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_factura_obtener_por_id`$$
CREATE PROCEDURE `sp_estado_factura_obtener_por_id`(IN p_id_estado_factura INT)
BEGIN
    SELECT id_estado_factura, descripcion_estado, activo
    FROM estado_factura
    WHERE id_estado_factura = p_id_estado_factura;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_factura_insertar`$$
CREATE PROCEDURE `sp_estado_factura_insertar`(
    IN p_descripcion_estado VARCHAR(30),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_descripcion_estado, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La descripción del estado de factura es obligatoria.';
    END IF;
    IF EXISTS (SELECT 1 FROM estado_factura WHERE descripcion_estado = TRIM(p_descripcion_estado)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe ese estado de factura.';
    END IF;

    INSERT INTO estado_factura (descripcion_estado, activo)
    VALUES (TRIM(p_descripcion_estado), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_estado_factura_actualizar`$$
CREATE PROCEDURE `sp_estado_factura_actualizar`(
    IN p_id_estado_factura INT,
    IN p_descripcion_estado VARCHAR(30)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM estado_factura WHERE id_estado_factura = p_id_estado_factura) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de factura no existe.';
    END IF;
    IF TRIM(COALESCE(p_descripcion_estado, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La descripción del estado de factura es obligatoria.';
    END IF;
    IF EXISTS (SELECT 1 FROM estado_factura WHERE descripcion_estado = TRIM(p_descripcion_estado) AND id_estado_factura <> p_id_estado_factura) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otro estado de factura con esa descripción.';
    END IF;

    UPDATE estado_factura
    SET descripcion_estado = TRIM(p_descripcion_estado)
    WHERE id_estado_factura = p_id_estado_factura;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_factura_eliminar`$$
CREATE PROCEDURE `sp_estado_factura_eliminar`(IN p_id_estado_factura INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM estado_factura WHERE id_estado_factura = p_id_estado_factura) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de factura no existe.';
    END IF;
    UPDATE estado_factura SET activo = 0 WHERE id_estado_factura = p_id_estado_factura;
END$$

DROP PROCEDURE IF EXISTS `sp_estado_factura_restaurar`$$
CREATE PROCEDURE `sp_estado_factura_restaurar`(IN p_id_estado_factura INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM estado_factura WHERE id_estado_factura = p_id_estado_factura) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de factura no existe.';
    END IF;
    UPDATE estado_factura SET activo = 1 WHERE id_estado_factura = p_id_estado_factura;
END$$

-- ============================================================================
-- 13. TIPO_ITEM (bandera lógica: activo)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_tipo_item_listar`$$
CREATE PROCEDURE `sp_tipo_item_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_tipo_item, item_descripcion, activo
    FROM tipo_item
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY item_descripcion ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_tipo_item_obtener_por_id`$$
CREATE PROCEDURE `sp_tipo_item_obtener_por_id`(IN p_id_tipo_item INT)
BEGIN
    SELECT id_tipo_item, item_descripcion, activo
    FROM tipo_item
    WHERE id_tipo_item = p_id_tipo_item;
END$$

DROP PROCEDURE IF EXISTS `sp_tipo_item_insertar`$$
CREATE PROCEDURE `sp_tipo_item_insertar`(
    IN p_item_descripcion VARCHAR(30),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_item_descripcion, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La descripción del tipo de ítem es obligatoria.';
    END IF;
    IF EXISTS (SELECT 1 FROM tipo_item WHERE item_descripcion = TRIM(p_item_descripcion)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe ese tipo de ítem.';
    END IF;

    INSERT INTO tipo_item (item_descripcion, activo)
    VALUES (TRIM(p_item_descripcion), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_tipo_item_actualizar`$$
CREATE PROCEDURE `sp_tipo_item_actualizar`(
    IN p_id_tipo_item INT,
    IN p_item_descripcion VARCHAR(30)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM tipo_item WHERE id_tipo_item = p_id_tipo_item) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo de ítem no existe.';
    END IF;
    IF TRIM(COALESCE(p_item_descripcion, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La descripción del tipo de ítem es obligatoria.';
    END IF;
    IF EXISTS (SELECT 1 FROM tipo_item WHERE item_descripcion = TRIM(p_item_descripcion) AND id_tipo_item <> p_id_tipo_item) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otro tipo de ítem con esa descripción.';
    END IF;

    UPDATE tipo_item
    SET item_descripcion = TRIM(p_item_descripcion)
    WHERE id_tipo_item = p_id_tipo_item;
END$$

DROP PROCEDURE IF EXISTS `sp_tipo_item_eliminar`$$
CREATE PROCEDURE `sp_tipo_item_eliminar`(IN p_id_tipo_item INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM tipo_item WHERE id_tipo_item = p_id_tipo_item) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo de ítem no existe.';
    END IF;
    UPDATE tipo_item SET activo = 0 WHERE id_tipo_item = p_id_tipo_item;
END$$

DROP PROCEDURE IF EXISTS `sp_tipo_item_restaurar`$$
CREATE PROCEDURE `sp_tipo_item_restaurar`(IN p_id_tipo_item INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM tipo_item WHERE id_tipo_item = p_id_tipo_item) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo de ítem no existe.';
    END IF;
    UPDATE tipo_item SET activo = 1 WHERE id_tipo_item = p_id_tipo_item;
END$$

-- ============================================================================
-- 14. CATEGORIA_PRODUCTO (bandera lógica nativa: estado)
-- ============================================================================
DROP PROCEDURE IF EXISTS `sp_categoria_producto_listar`$$
CREATE PROCEDURE `sp_categoria_producto_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_categoria_producto, nombre_categoria, descripcion, estado
    FROM categoria_producto
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR estado = 1
    ORDER BY nombre_categoria ASC;
END$$

DROP PROCEDURE IF EXISTS `sp_categoria_producto_obtener_por_id`$$
CREATE PROCEDURE `sp_categoria_producto_obtener_por_id`(IN p_id_categoria_producto INT)
BEGIN
    SELECT id_categoria_producto, nombre_categoria, descripcion, estado
    FROM categoria_producto
    WHERE id_categoria_producto = p_id_categoria_producto;
END$$

DROP PROCEDURE IF EXISTS `sp_categoria_producto_insertar`$$
CREATE PROCEDURE `sp_categoria_producto_insertar`(
    IN p_nombre_categoria VARCHAR(60),
    IN p_descripcion VARCHAR(200),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(COALESCE(p_nombre_categoria, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la categoría es obligatorio.';
    END IF;
    IF TRIM(COALESCE(p_descripcion, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La descripción de la categoría es obligatoria.';
    END IF;
    IF EXISTS (SELECT 1 FROM categoria_producto WHERE nombre_categoria = TRIM(p_nombre_categoria)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe una categoría con ese nombre.';
    END IF;

    INSERT INTO categoria_producto (nombre_categoria, descripcion, estado)
    VALUES (TRIM(p_nombre_categoria), TRIM(p_descripcion), 1);

    SET p_id_generado = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS `sp_categoria_producto_actualizar`$$
CREATE PROCEDURE `sp_categoria_producto_actualizar`(
    IN p_id_categoria_producto INT,
    IN p_nombre_categoria VARCHAR(60),
    IN p_descripcion VARCHAR(200)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM categoria_producto WHERE id_categoria_producto = p_id_categoria_producto) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La categoría de producto no existe.';
    END IF;
    IF TRIM(COALESCE(p_nombre_categoria, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la categoría es obligatorio.';
    END IF;
    IF TRIM(COALESCE(p_descripcion, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La descripción de la categoría es obligatoria.';
    END IF;
    IF EXISTS (SELECT 1 FROM categoria_producto WHERE nombre_categoria = TRIM(p_nombre_categoria) AND id_categoria_producto <> p_id_categoria_producto) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya existe otra categoría con ese nombre.';
    END IF;

    UPDATE categoria_producto
    SET nombre_categoria = TRIM(p_nombre_categoria),
        descripcion = TRIM(p_descripcion)
    WHERE id_categoria_producto = p_id_categoria_producto;
END$$

DROP PROCEDURE IF EXISTS `sp_categoria_producto_eliminar`$$
CREATE PROCEDURE `sp_categoria_producto_eliminar`(IN p_id_categoria_producto INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM categoria_producto WHERE id_categoria_producto = p_id_categoria_producto) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La categoría de producto no existe.';
    END IF;
    UPDATE categoria_producto SET estado = 0 WHERE id_categoria_producto = p_id_categoria_producto;
END$$

DROP PROCEDURE IF EXISTS `sp_categoria_producto_restaurar`$$
CREATE PROCEDURE `sp_categoria_producto_restaurar`(IN p_id_categoria_producto INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM categoria_producto WHERE id_categoria_producto = p_id_categoria_producto) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La categoría de producto no existe.';
    END IF;
    UPDATE categoria_producto SET estado = 1 WHERE id_categoria_producto = p_id_categoria_producto;
END$$

DELIMITER ;
