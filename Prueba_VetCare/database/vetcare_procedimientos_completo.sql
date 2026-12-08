-- ============================================================================
-- VetCare - Script Consolidado: Eliminado Logico, Triggers y Procedimientos
-- Incluye migraciones de ruta_imagen en producto y medicamento
-- ============================================================================

-- ============================================================================
-- VetCare - 01: Migración Idempotente para Eliminado Lógico y Triggers
-- Motor: MySQL 8.0+ | Esquema: vetcare
-- ============================================================================
-- Agrega la columna `activo TINYINT NOT NULL DEFAULT 1` a las 25 tablas que
-- aún no contaban con bandera lógica (`activo` o `estado`), de modo que las
-- 35 tablas del esquema soporten eliminado lógico y restauración sin perder
-- integridad referencial ni historial clínico/contable.
-- ============================================================================

USE `vetcare`;

-- Duración estándar de citas para validar intervalos y no solo horas idénticas.
DROP PROCEDURE IF EXISTS `sp_migrar_duracion_cita`;
DELIMITER $$
CREATE PROCEDURE `sp_migrar_duracion_cita`()
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'cita' AND COLUMN_NAME = 'duracion_minutos'
    ) THEN
        ALTER TABLE `cita` ADD COLUMN `duracion_minutos` SMALLINT UNSIGNED NOT NULL DEFAULT 30 AFTER `hora_cita`;
    END IF;
END$$
DELIMITER ;
CALL `sp_migrar_duracion_cita`();
DROP PROCEDURE IF EXISTS `sp_migrar_duracion_cita`;

DROP PROCEDURE IF EXISTS `sp_migrar_agregar_columna_activo`;

DELIMITER $$

CREATE PROCEDURE `sp_migrar_agregar_columna_activo`(
    IN p_tabla VARCHAR(64)
)
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = p_tabla
          AND COLUMN_NAME = 'activo'
    ) THEN
        SET @ddl = CONCAT(
            'ALTER TABLE `', p_tabla, '` ADD COLUMN `activo` TINYINT NOT NULL DEFAULT 1'
        );
        PREPARE stmt FROM @ddl;
        EXECUTE stmt;
        DEALLOCATE PREPARE stmt;
    END IF;
END$$

DELIMITER ;

-- Tablas que YA poseen bandera lógica:
--   `activo`: rol, cliente, usuario
--   `estado`: empleado, veterinario, servicio, horario_veterinario, agenda,
--             categoria_producto, producto

-- Aplicar `activo TINYINT NOT NULL DEFAULT 1` a las 25 tablas restantes:
CALL `sp_migrar_agregar_columna_activo`('tipo_empleado');
CALL `sp_migrar_agregar_columna_activo`('especialidad');
CALL `sp_migrar_agregar_columna_activo`('especie');
CALL `sp_migrar_agregar_columna_activo`('raza');
CALL `sp_migrar_agregar_columna_activo`('sexo');
CALL `sp_migrar_agregar_columna_activo`('color');
CALL `sp_migrar_agregar_columna_activo`('estado_esterilizacion');
CALL `sp_migrar_agregar_columna_activo`('estado_paciente');
CALL `sp_migrar_agregar_columna_activo`('paciente');
CALL `sp_migrar_agregar_columna_activo`('estado_cita');
CALL `sp_migrar_agregar_columna_activo`('cita');
CALL `sp_migrar_agregar_columna_activo`('cita_servicio');
CALL `sp_migrar_agregar_columna_activo`('consulta');
CALL `sp_migrar_agregar_columna_activo`('diagnostico');
CALL `sp_migrar_agregar_columna_activo`('medicamento');
CALL `sp_migrar_agregar_columna_activo`('tratamiento_medicamento');
CALL `sp_migrar_agregar_columna_activo`('vacuna');
CALL `sp_migrar_agregar_columna_activo`('vacunaciones');
CALL `sp_migrar_agregar_columna_activo`('metodo_pago');
CALL `sp_migrar_agregar_columna_activo`('estado_factura');
CALL `sp_migrar_agregar_columna_activo`('factura');
CALL `sp_migrar_agregar_columna_activo`('tipo_item');
CALL `sp_migrar_agregar_columna_activo`('proveedor');
CALL `sp_migrar_agregar_columna_activo`('detalle_factura');
CALL `sp_migrar_agregar_columna_activo`('stock_almacen');

DROP PROCEDURE IF EXISTS `sp_migrar_agregar_columna_activo`;

-- ============================================================================
-- Actualización de Triggers de `cita` para respetar el eliminado lógico
-- ============================================================================
DROP TRIGGER IF EXISTS `vetcare`.`bi_cita_evitar_horario_duplicado`;
DROP TRIGGER IF EXISTS `vetcare`.`bu_cita_evitar_horario_duplicado`;

DELIMITER $$

CREATE TRIGGER `vetcare`.`bi_cita_evitar_horario_duplicado`
BEFORE INSERT ON `vetcare`.`cita`
FOR EACH ROW
BEGIN
    IF NEW.`duracion_minutos` = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La duración de la cita debe ser mayor que cero.';
    END IF;
    IF NEW.`activo` = 1 AND EXISTS (
        SELECT 1
        FROM `vetcare`.`estado_cita` AS estado_nuevo
        WHERE estado_nuevo.`id_estado_cita` = NEW.`id_estado_cita`
          AND estado_nuevo.`bloquea_horario` = 1
    ) AND EXISTS (
        SELECT 1
        FROM `vetcare`.`cita` AS cita_existente
        INNER JOIN `vetcare`.`estado_cita` AS estado_existente
            ON estado_existente.`id_estado_cita` = cita_existente.`id_estado_cita`
        WHERE cita_existente.`activo` = 1
          AND TIMESTAMP(cita_existente.`fecha_cita`, cita_existente.`hora_cita`)
              < TIMESTAMP(NEW.`fecha_cita`, NEW.`hora_cita`) + INTERVAL NEW.`duracion_minutos` MINUTE
          AND TIMESTAMP(NEW.`fecha_cita`, NEW.`hora_cita`)
              < TIMESTAMP(cita_existente.`fecha_cita`, cita_existente.`hora_cita`) + INTERVAL cita_existente.`duracion_minutos` MINUTE
          AND cita_existente.`id_veterinario` = NEW.`id_veterinario`
          AND estado_existente.`bloquea_horario` = 1
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El veterinario ya tiene una cita activa en esa fecha y hora';
    END IF;
END$$

CREATE TRIGGER `vetcare`.`bu_cita_evitar_horario_duplicado`
BEFORE UPDATE ON `vetcare`.`cita`
FOR EACH ROW
BEGIN
    IF NEW.`duracion_minutos` = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La duración de la cita debe ser mayor que cero.';
    END IF;
    IF NEW.`activo` = 1 AND EXISTS (
        SELECT 1
        FROM `vetcare`.`estado_cita` AS estado_nuevo
        WHERE estado_nuevo.`id_estado_cita` = NEW.`id_estado_cita`
          AND estado_nuevo.`bloquea_horario` = 1
    ) AND EXISTS (
        SELECT 1
        FROM `vetcare`.`cita` AS cita_existente
        INNER JOIN `vetcare`.`estado_cita` AS estado_existente
            ON estado_existente.`id_estado_cita` = cita_existente.`id_estado_cita`
        WHERE cita_existente.`activo` = 1
          AND TIMESTAMP(cita_existente.`fecha_cita`, cita_existente.`hora_cita`)
              < TIMESTAMP(NEW.`fecha_cita`, NEW.`hora_cita`) + INTERVAL NEW.`duracion_minutos` MINUTE
          AND TIMESTAMP(NEW.`fecha_cita`, NEW.`hora_cita`)
              < TIMESTAMP(cita_existente.`fecha_cita`, cita_existente.`hora_cita`) + INTERVAL cita_existente.`duracion_minutos` MINUTE
          AND cita_existente.`id_veterinario` = NEW.`id_veterinario`
          AND cita_existente.`id_cita` <> OLD.`id_cita`
          AND estado_existente.`bloquea_horario` = 1
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El veterinario ya tiene una cita activa en esa fecha y hora';
    END IF;
END$$

DELIMITER ;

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
    IF TRIM(COALESCE(p_numero_proveedor, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El número de contacto del proveedor es obligatorio.';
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
    IF NOT EXISTS (SELECT 1 FROM producto WHERE id_producto = p_id_producto) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El producto no existe.';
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
    DECLARE v_filas INT DEFAULT 0;
    IF p_delta <> 0 THEN
        UPDATE stock_almacen
        SET cantidad_actual = cantidad_actual + p_delta,
            fecha_actualizacion = NOW()
        WHERE producto_id_producto = p_id_producto
          AND activo = 1
          AND cantidad_actual + p_delta >= 0;
        SET v_filas = ROW_COUNT();

        IF v_filas = 0 AND NOT EXISTS (
            SELECT 1 FROM stock_almacen WHERE producto_id_producto = p_id_producto AND activo = 1
        ) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No existe un registro de stock activo para ese producto.';
        END IF;
        IF v_filas = 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock insuficiente para realizar la operación.';
        END IF;
    END IF;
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
    IF p_id_consulta IS NOT NULL AND NOT EXISTS (
        SELECT 1
        FROM consulta co
        INNER JOIN paciente p ON p.codigo_paciente = co.id_paciente
        WHERE co.id_consulta = p_id_consulta
          AND co.activo = 1
          AND p.id_cliente = p_id_cliente
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La consulta asociada no existe, está inactiva o pertenece a otro cliente.';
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
    DECLARE v_activo TINYINT DEFAULT NULL;
    DECLARE v_id_cliente VARCHAR(13);
    DECLARE v_estado_anterior VARCHAR(30) DEFAULT '';
    DECLARE v_estado_nuevo VARCHAR(30) DEFAULT NULL;
    DECLARE v_anulada_anterior TINYINT DEFAULT 0;
    DECLARE v_anulada_nueva TINYINT DEFAULT 0;
    DECLARE v_id_producto INT;
    DECLARE v_cantidad DECIMAL(12,2);
    DECLARE v_fin TINYINT DEFAULT 0;
    DECLARE cur_productos CURSOR FOR
        SELECT producto_id_producto, SUM(cantidad)
        FROM detalle_factura
        WHERE id_factura = p_id_factura AND activo = 1 AND producto_id_producto IS NOT NULL
        GROUP BY producto_id_producto;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fin = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    SELECT f.activo, f.id_cliente, ef.descripcion_estado
    INTO v_activo, v_id_cliente, v_estado_anterior
    FROM factura f
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    WHERE f.id_factura = p_id_factura
    FOR UPDATE;

    IF v_activo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La factura no existe.';
    END IF;

    SELECT descripcion_estado INTO v_estado_nuevo
    FROM estado_factura
    WHERE id_estado_factura = p_id_estado_factura;

    IF v_estado_nuevo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El estado de factura no existe.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM metodo_pago WHERE id_metodo_pago = p_id_metodo_pago) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El método de pago no existe.';
    END IF;
    IF p_id_consulta IS NOT NULL AND NOT EXISTS (
        SELECT 1
        FROM consulta co
        INNER JOIN paciente p ON p.codigo_paciente = co.id_paciente
        WHERE co.id_consulta = p_id_consulta
          AND co.activo = 1
          AND p.id_cliente = v_id_cliente
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La consulta asociada no existe, está inactiva o pertenece a otro cliente.';
    END IF;

    SET v_anulada_anterior = IF(LOWER(v_estado_anterior) LIKE '%anulad%' OR LOWER(v_estado_anterior) LIKE '%cancel%', 1, 0);
    SET v_anulada_nueva = IF(LOWER(v_estado_nuevo) LIKE '%anulad%' OR LOWER(v_estado_nuevo) LIKE '%cancel%', 1, 0);

    IF v_activo = 1 AND v_anulada_anterior <> v_anulada_nueva THEN
        IF EXISTS (
            SELECT 1 FROM detalle_factura
            WHERE id_factura = p_id_factura AND activo = 1
              AND producto_id_producto IS NOT NULL AND cantidad <> FLOOR(cantidad)
        ) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La factura contiene cantidades fraccionarias de producto; ajuste esas líneas antes de modificar el inventario.';
        END IF;
        SET v_fin = 0;
        OPEN cur_productos;
        bucle: LOOP
            FETCH cur_productos INTO v_id_producto, v_cantidad;
            IF v_fin = 1 THEN LEAVE bucle; END IF;
            IF v_anulada_nueva = 1 THEN
                CALL sp_stock_almacen_ajustar(v_id_producto, CAST(v_cantidad AS SIGNED));
            ELSE
                CALL sp_stock_almacen_ajustar(v_id_producto, -CAST(v_cantidad AS SIGNED));
            END IF;
        END LOOP;
        CLOSE cur_productos;
    END IF;

    UPDATE factura
    SET id_estado_factura = p_id_estado_factura,
        id_metodo_pago = p_id_metodo_pago,
        id_consulta = p_id_consulta
    WHERE id_factura = p_id_factura;
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS `sp_factura_eliminar`$$
CREATE PROCEDURE `sp_factura_eliminar`(IN p_id_factura INT)
BEGIN
    DECLARE v_activo TINYINT DEFAULT NULL;
    DECLARE v_estado_actual VARCHAR(30) DEFAULT '';
    DECLARE v_es_anulada TINYINT DEFAULT 0;
    DECLARE v_id_producto INT;
    DECLARE v_cantidad DECIMAL(12,2);
    DECLARE v_fin TINYINT DEFAULT 0;
    DECLARE cur_productos CURSOR FOR
        SELECT producto_id_producto, SUM(cantidad)
        FROM detalle_factura
        WHERE id_factura = p_id_factura AND activo = 1 AND producto_id_producto IS NOT NULL
        GROUP BY producto_id_producto;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fin = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    SELECT f.activo, ef.descripcion_estado
    INTO v_activo, v_estado_actual
    FROM factura f
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    WHERE f.id_factura = p_id_factura
    FOR UPDATE;
    IF v_activo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La factura no existe.';
    END IF;
    SET v_es_anulada = IF(LOWER(v_estado_actual) LIKE '%anulad%' OR LOWER(v_estado_actual) LIKE '%cancel%', 1, 0);
    IF v_activo = 1 THEN
        IF v_es_anulada = 0 THEN
            IF EXISTS (
                SELECT 1 FROM detalle_factura
                WHERE id_factura = p_id_factura AND activo = 1
                  AND producto_id_producto IS NOT NULL AND cantidad <> FLOOR(cantidad)
            ) THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La factura contiene cantidades fraccionarias de producto; ajuste esas líneas antes de modificar el inventario.';
            END IF;
            OPEN cur_productos;
            bucle: LOOP
                FETCH cur_productos INTO v_id_producto, v_cantidad;
                IF v_fin = 1 THEN LEAVE bucle; END IF;
                CALL sp_stock_almacen_ajustar(v_id_producto, CAST(v_cantidad AS SIGNED));
            END LOOP;
            CLOSE cur_productos;
        END IF;
        UPDATE factura SET activo = 0 WHERE id_factura = p_id_factura;
    END IF;
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS `sp_factura_restaurar`$$
CREATE PROCEDURE `sp_factura_restaurar`(IN p_id_factura INT)
BEGIN
    DECLARE v_activo TINYINT DEFAULT NULL;
    DECLARE v_estado_actual VARCHAR(30) DEFAULT '';
    DECLARE v_es_anulada TINYINT DEFAULT 0;
    DECLARE v_id_producto INT;
    DECLARE v_cantidad DECIMAL(12,2);
    DECLARE v_fin TINYINT DEFAULT 0;
    DECLARE cur_productos CURSOR FOR
        SELECT producto_id_producto, SUM(cantidad)
        FROM detalle_factura
        WHERE id_factura = p_id_factura AND activo = 1 AND producto_id_producto IS NOT NULL
        GROUP BY producto_id_producto;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fin = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    SELECT f.activo, ef.descripcion_estado
    INTO v_activo, v_estado_actual
    FROM factura f
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    WHERE f.id_factura = p_id_factura
    FOR UPDATE;
    IF v_activo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La factura no existe.';
    END IF;
    SET v_es_anulada = IF(LOWER(v_estado_actual) LIKE '%anulad%' OR LOWER(v_estado_actual) LIKE '%cancel%', 1, 0);
    IF v_activo = 0 THEN
        IF v_es_anulada = 0 THEN
            IF EXISTS (
                SELECT 1 FROM detalle_factura
                WHERE id_factura = p_id_factura AND activo = 1
                  AND producto_id_producto IS NOT NULL AND cantidad <> FLOOR(cantidad)
            ) THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La factura contiene cantidades fraccionarias de producto; ajuste esas líneas antes de modificar el inventario.';
            END IF;
            OPEN cur_productos;
            bucle: LOOP
                FETCH cur_productos INTO v_id_producto, v_cantidad;
                IF v_fin = 1 THEN LEAVE bucle; END IF;
                CALL sp_stock_almacen_ajustar(v_id_producto, -CAST(v_cantidad AS SIGNED));
            END LOOP;
            CLOSE cur_productos;
        END IF;
        UPDATE factura SET activo = 1 WHERE id_factura = p_id_factura;
    END IF;
    COMMIT;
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
    DECLARE v_estado_factura VARCHAR(30) DEFAULT NULL;
    DECLARE v_factura_activa TINYINT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad debe ser mayor que cero.';
    END IF;
    IF p_precio_unitario IS NULL OR p_precio_unitario < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio unitario no puede ser negativo.';
    END IF;
    IF COALESCE(p_descuento, 0.00) < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El descuento no puede ser negativo.';
    END IF;
    IF COALESCE(p_impuesto, 0.00) < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El impuesto no puede ser negativo.';
    END IF;
    IF COALESCE(p_descuento, 0.00) > (p_cantidad * p_precio_unitario) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El descuento no puede superar el subtotal de la línea.';
    END IF;
    IF p_id_producto IS NOT NULL AND p_cantidad <> FLOOR(p_cantidad) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad de productos debe ser un número entero.';
    END IF;
    -- Validar restricción chk_detalle_factura_un_tipo: exactamente uno entre servicio o producto
    IF (p_id_servicio IS NULL AND p_id_producto IS NULL)
       OR (p_id_servicio IS NOT NULL AND p_id_producto IS NOT NULL) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cada línea debe referenciar exactamente un servicio o un producto, nunca ambos ni ninguno.';
    END IF;

    SELECT f.activo, ef.descripcion_estado
    INTO v_factura_activa, v_estado_factura
    FROM factura f
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    WHERE f.id_factura = p_id_factura
    FOR UPDATE;

    IF v_factura_activa IS NULL OR v_factura_activa = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La factura no existe o está inactiva.';
    END IF;
    IF LOWER(v_estado_factura) LIKE '%anulad%' OR LOWER(v_estado_factura) LIKE '%cancel%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden modificar los detalles de una factura anulada.';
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

    IF p_id_producto IS NOT NULL THEN
        CALL sp_stock_almacen_ajustar(p_id_producto, -CAST(p_cantidad AS SIGNED));
    END IF;

    CALL sp_factura_recalcular_totales(p_id_factura);
    COMMIT;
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
    DECLARE v_cantidad_anterior DECIMAL(5,2);
    DECLARE v_id_producto INT;
    DECLARE v_activo TINYINT;
    DECLARE v_factura_activa TINYINT;
    DECLARE v_estado_factura VARCHAR(30) DEFAULT '';
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT df.id_factura, df.cantidad, df.producto_id_producto, df.activo, f.activo, ef.descripcion_estado
    INTO v_id_factura, v_cantidad_anterior, v_id_producto, v_activo, v_factura_activa, v_estado_factura
    FROM detalle_factura df
    INNER JOIN factura f ON f.id_factura = df.id_factura
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    WHERE df.id_detalle_factura = p_id_detalle_factura
    FOR UPDATE;

    IF v_id_factura IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El detalle de factura no existe.';
    END IF;
    IF v_factura_activa = 0 OR LOWER(v_estado_factura) LIKE '%anulad%' OR LOWER(v_estado_factura) LIKE '%cancel%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden modificar los detalles de una factura inactiva o anulada.';
    END IF;
    IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad debe ser mayor que cero.';
    END IF;
    IF p_precio_unitario IS NULL OR p_precio_unitario < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio unitario no puede ser negativo.';
    END IF;
    IF COALESCE(p_descuento, 0.00) < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El descuento no puede ser negativo.';
    END IF;
    IF COALESCE(p_impuesto, 0.00) < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El impuesto no puede ser negativo.';
    END IF;
    IF COALESCE(p_descuento, 0.00) > (p_cantidad * p_precio_unitario) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El descuento no puede superar el subtotal de la línea.';
    END IF;
    IF v_id_producto IS NOT NULL AND (p_cantidad <> FLOOR(p_cantidad) OR v_cantidad_anterior <> FLOOR(v_cantidad_anterior)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad de productos debe ser un número entero.';
    END IF;

    IF v_activo = 1 AND v_factura_activa = 1 AND v_id_producto IS NOT NULL THEN
        CALL sp_stock_almacen_ajustar(v_id_producto, CAST(v_cantidad_anterior - p_cantidad AS SIGNED));
    END IF;

    UPDATE detalle_factura
    SET cantidad = p_cantidad,
        precio_unitario = p_precio_unitario,
        descuento = COALESCE(p_descuento, 0.00),
        impuesto = COALESCE(p_impuesto, 0.00)
    WHERE id_detalle_factura = p_id_detalle_factura;

    CALL sp_factura_recalcular_totales(v_id_factura);
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS `sp_detalle_factura_eliminar`$$
CREATE PROCEDURE `sp_detalle_factura_eliminar`(IN p_id_detalle_factura INT)
BEGIN
    DECLARE v_id_factura INT;
    DECLARE v_id_producto INT;
    DECLARE v_cantidad DECIMAL(5,2);
    DECLARE v_activo TINYINT;
    DECLARE v_factura_activa TINYINT;
    DECLARE v_estado_factura VARCHAR(30) DEFAULT '';
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT df.id_factura, df.producto_id_producto, df.cantidad, df.activo, f.activo, ef.descripcion_estado
    INTO v_id_factura, v_id_producto, v_cantidad, v_activo, v_factura_activa, v_estado_factura
    FROM detalle_factura df
    INNER JOIN factura f ON f.id_factura = df.id_factura
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    WHERE df.id_detalle_factura = p_id_detalle_factura
    FOR UPDATE;

    IF v_id_factura IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El detalle de factura no existe.';
    END IF;
    IF v_factura_activa = 0 OR LOWER(v_estado_factura) LIKE '%anulad%' OR LOWER(v_estado_factura) LIKE '%cancel%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden modificar los detalles de una factura inactiva o anulada.';
    END IF;

    IF v_activo = 1 AND v_factura_activa = 1 AND v_id_producto IS NOT NULL THEN
        IF v_cantidad <> FLOOR(v_cantidad) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad del producto debe ser entera para ajustar el inventario.';
        END IF;
        CALL sp_stock_almacen_ajustar(v_id_producto, CAST(v_cantidad AS SIGNED));
    END IF;
    UPDATE detalle_factura SET activo = 0 WHERE id_detalle_factura = p_id_detalle_factura;
    CALL sp_factura_recalcular_totales(v_id_factura);
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS `sp_detalle_factura_restaurar`$$
CREATE PROCEDURE `sp_detalle_factura_restaurar`(IN p_id_detalle_factura INT)
BEGIN
    DECLARE v_id_factura INT;
    DECLARE v_id_producto INT;
    DECLARE v_cantidad DECIMAL(5,2);
    DECLARE v_activo TINYINT;
    DECLARE v_factura_activa TINYINT;
    DECLARE v_estado_factura VARCHAR(30) DEFAULT '';
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT df.id_factura, df.producto_id_producto, df.cantidad, df.activo, f.activo, ef.descripcion_estado
    INTO v_id_factura, v_id_producto, v_cantidad, v_activo, v_factura_activa, v_estado_factura
    FROM detalle_factura df
    INNER JOIN factura f ON f.id_factura = df.id_factura
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    WHERE df.id_detalle_factura = p_id_detalle_factura
    FOR UPDATE;

    IF v_id_factura IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El detalle de factura no existe.';
    END IF;
    IF v_factura_activa = 0 OR LOWER(v_estado_factura) LIKE '%anulad%' OR LOWER(v_estado_factura) LIKE '%cancel%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden modificar los detalles de una factura inactiva o anulada.';
    END IF;

    IF v_activo = 0 AND v_factura_activa = 1 AND v_id_producto IS NOT NULL THEN
        IF v_cantidad <> FLOOR(v_cantidad) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad del producto debe ser entera para ajustar el inventario.';
        END IF;
        CALL sp_stock_almacen_ajustar(v_id_producto, -CAST(v_cantidad AS SIGNED));
    END IF;
    UPDATE detalle_factura SET activo = 1 WHERE id_detalle_factura = p_id_detalle_factura;
    CALL sp_factura_recalcular_totales(v_id_factura);
    COMMIT;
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
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    WHERE s.estado = 1
      AND LOWER(ef.descripcion_estado) NOT LIKE '%anulad%'
      AND LOWER(ef.descripcion_estado) NOT LIKE '%cancel%'
    GROUP BY s.id_servicio, s.nombre_servicio
    ORDER BY total_facturado DESC, cantidad_vendida DESC
    LIMIT v_limite;
END$$

DELIMITER ;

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
