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
