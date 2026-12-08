-- ============================================================================
-- VetCare - Script SQL Consolidado Completo (vetcare_database_completo.sql)
-- Motor: MySQL 8.0+ | Esquema: vetcare | Codificación: UTF-8 (utf8mb4)
-- ============================================================================
-- Contenido en orden de ejecución y dependencias (100% idempotente):
--   SECCIÓN 1: Creación del esquema `vetcare` y las 38 tablas base
--              (35 tablas principales + 3 tablas de Cierre de Caja).
--   SECCIÓN 2: Migraciones idempotentes de columnas (`duracion_minutos`,
--              eliminado lógico `activo`, `ruta_imagen`, `nombre_raza`).
--   SECCIÓN 3: Triggers de agenda de citas e integridad obligatoria de caja.
--   SECCIÓN 4: 253 Procedimientos Almacenados únicos sin duplicados
--              (Catálogos, Personal/Clientes/Pacientes, Clínica,
--              Inventario/Facturación/Dashboard y Cierre de Caja).
--   SECCIÓN 5: Datos iniciales, catálogos ampliados (especies, 153 razas,
--              25 productos demo, 10 medicamentos y 10 vacunas más usadas,
--              usuarios demo y sincronización de rutas de imágenes).
-- ============================================================================

-- ============================================================================
-- SECCIÓN 1: ESQUEMA Y TABLAS BASE (38 TABLAS)
-- ============================================================================

SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0;
SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0;
SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

-- -----------------------------------------------------
-- Schema vetcare
-- -----------------------------------------------------

-- -----------------------------------------------------
-- Schema vetcare
-- -----------------------------------------------------
CREATE SCHEMA IF NOT EXISTS `vetcare` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE `vetcare` ;

-- -----------------------------------------------------
-- Table `rol`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `rol` (
  `id_rol` INT NOT NULL AUTO_INCREMENT,
  `nombre` NVARCHAR(50) NOT NULL,
  `descripcion_rol` NVARCHAR(255) NOT NULL,
  `activo` TINYINT NOT NULL,
  PRIMARY KEY (`id_rol`),
  UNIQUE INDEX `tipo_roles_UNIQUE` (`nombre` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `tipo_empleado`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `tipo_empleado` (
  `id_tipo_empleado` INT NOT NULL AUTO_INCREMENT,
  `nombre_tipo_empleado` VARCHAR(50) NOT NULL,
  PRIMARY KEY (`id_tipo_empleado`),
  UNIQUE INDEX `nombre_tipo_empleado_UNIQUE` (`nombre_tipo_empleado` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `empleado`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `empleado` (
  `num_identidad_empleado` VARCHAR(13) NOT NULL,
  `nombre_empleado` NVARCHAR(30) NOT NULL,
  `apellido_empleado` NVARCHAR(30) NOT NULL,
  `telefono_empleado` VARCHAR(9) NOT NULL,
  `correo_electronico_empleado` NVARCHAR(100) NOT NULL,
  `estado` TINYINT NOT NULL,
  `fecha_registro` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `id_tipo_empleado` INT NOT NULL,
  PRIMARY KEY (`num_identidad_empleado`),
  UNIQUE INDEX `id_usuario_UNIQUE` (`num_identidad_empleado` ASC) VISIBLE,
  UNIQUE INDEX `usuario_correo_UNIQUE` (`correo_electronico_empleado` ASC) VISIBLE,
  INDEX `fk_empleado_tipo_empleado1_idx` (`id_tipo_empleado` ASC) VISIBLE,
  CONSTRAINT `fk_empleado_tipo_empleado1`
    FOREIGN KEY (`id_tipo_empleado`)
    REFERENCES `tipo_empleado` (`id_tipo_empleado`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `especialidad`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `especialidad` (
  `id_especialidad` INT NOT NULL AUTO_INCREMENT,
  `nombre_especialidad` VARCHAR(45) NOT NULL,
  `descripcion_especialidad` VARCHAR(200) NULL,
  PRIMARY KEY (`id_especialidad`),
  UNIQUE INDEX `nombre_especialidad_UNIQUE` (`nombre_especialidad` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `veterinario`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `veterinario` (
  `id_veterinario` INT NOT NULL AUTO_INCREMENT,
  `codigo_colegiado` INT NULL,
  `estado` TINYINT NOT NULL,
  `num_identidad_empleado` VARCHAR(13) NOT NULL,
  `id_especialidad` INT NOT NULL,
  PRIMARY KEY (`id_veterinario`),
  UNIQUE INDEX `id_veterinario_UNIQUE` (`id_veterinario` ASC) VISIBLE,
  UNIQUE INDEX `codigo_colegiado_UNIQUE` (`codigo_colegiado` ASC) VISIBLE,
  INDEX `fk_veterinario_usuario1_idx` (`num_identidad_empleado` ASC) VISIBLE,
  INDEX `fk_veterinario_especialidad1_idx` (`id_especialidad` ASC) VISIBLE,
  UNIQUE INDEX `id_empleado_UNIQUE` (`num_identidad_empleado` ASC) VISIBLE,
  CONSTRAINT `fk_veterinario_empleado1`
    FOREIGN KEY (`num_identidad_empleado`)
    REFERENCES `empleado` (`num_identidad_empleado`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_veterinario_especialidad1`
    FOREIGN KEY (`id_especialidad`)
    REFERENCES `especialidad` (`id_especialidad`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `cliente`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `cliente` (
  `num_identidad_cliente` VARCHAR(13) NOT NULL,
  `nombre` NVARCHAR(45) NOT NULL,
  `cliente_apellidos` VARCHAR(45) NOT NULL,
  `telefono` VARCHAR(9) NOT NULL,
  `correo_electronico` VARCHAR(45) NULL,
  `direccion` NVARCHAR(200) NULL,
  `fecha_registro` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `activo` TINYINT NOT NULL,
  PRIMARY KEY (`num_identidad_cliente`))
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `especie`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `especie` (
  `id_especie` INT NOT NULL AUTO_INCREMENT,
  `nombre_especie` NVARCHAR(50) NOT NULL,
  PRIMARY KEY (`id_especie`),
  UNIQUE INDEX `nombre_especie_UNIQUE` (`nombre_especie` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `raza`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `raza` (
  `id_raza` INT NOT NULL AUTO_INCREMENT,
  `nombre_raza` NVARCHAR(30) NOT NULL,
  `id_especie` INT NOT NULL,
  PRIMARY KEY (`id_raza`),
  INDEX `fk_raza_especie1_idx` (`id_especie` ASC) VISIBLE,
  CONSTRAINT `fk_raza_especie1`
    FOREIGN KEY (`id_especie`)
    REFERENCES `especie` (`id_especie`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `sexo`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `sexo` (
  `id_sexo` INT NOT NULL AUTO_INCREMENT,
  `nombre_sexo` VARCHAR(15) NOT NULL,
  PRIMARY KEY (`id_sexo`),
  UNIQUE INDEX `nombre_sexo_UNIQUE` (`nombre_sexo` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `color`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `color` (
  `id_color` INT NOT NULL AUTO_INCREMENT,
  `nombre_color` NVARCHAR(30) NOT NULL,
  PRIMARY KEY (`id_color`),
  UNIQUE INDEX `nombre_color_UNIQUE` (`nombre_color` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `estado_esterilizacion`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `estado_esterilizacion` (
  `id_estado_esterilizacion` INT NOT NULL AUTO_INCREMENT,
  `nombre_estado_esterilizacion` NVARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_estado_esterilizacion`),
  UNIQUE INDEX `nombre_estado_esterilizacion_UNIQUE` (`nombre_estado_esterilizacion` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `estado_paciente`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `estado_paciente` (
  `id_estado_paciente` INT NOT NULL AUTO_INCREMENT,
  `nombre_estado_paciente` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_estado_paciente`),
  UNIQUE INDEX `nombre_estado_paciente_UNIQUE` (`nombre_estado_paciente` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `paciente`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `paciente` (
  `codigo_paciente` VARCHAR(7) NOT NULL,
  `nombre` NVARCHAR(30) NOT NULL,
  `apellido` VARCHAR(30) NULL,
  `fecha_nacimiento` DATE NULL,
  `peso_kg` DECIMAL(5,2) NULL,
  `nacimiento_estimado` TINYINT NOT NULL,
  `descripcion` NVARCHAR(100) NULL,
  `fecha_registro` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `id_cliente` VARCHAR(13) NOT NULL,
  `id_raza` INT NOT NULL,
  `id_sexo` INT NOT NULL,
  `id_color` INT NOT NULL,
  `id_estado_esterilizacion` INT NOT NULL,
  `id_estado_paciente` INT NOT NULL,
  INDEX `fk_mascota_propietario1_idx` (`id_cliente` ASC) VISIBLE,
  INDEX `fk_mascota_raza1_idx` (`id_raza` ASC) VISIBLE,
  INDEX `fk_paciente_sexo1_idx` (`id_sexo` ASC) VISIBLE,
  INDEX `fk_paciente_color1_idx` (`id_color` ASC) VISIBLE,
  INDEX `fk_paciente_estado_esterilizacion1_idx` (`id_estado_esterilizacion` ASC) VISIBLE,
  INDEX `fk_paciente_estado_paciente1_idx` (`id_estado_paciente` ASC) VISIBLE,
  PRIMARY KEY (`codigo_paciente`),
  CONSTRAINT `fk_mascota_propietario1`
    FOREIGN KEY (`id_cliente`)
    REFERENCES `cliente` (`num_identidad_cliente`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_mascota_raza1`
    FOREIGN KEY (`id_raza`)
    REFERENCES `raza` (`id_raza`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_paciente_sexo1`
    FOREIGN KEY (`id_sexo`)
    REFERENCES `sexo` (`id_sexo`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_paciente_color1`
    FOREIGN KEY (`id_color`)
    REFERENCES `color` (`id_color`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_paciente_estado_esterilizacion1`
    FOREIGN KEY (`id_estado_esterilizacion`)
    REFERENCES `estado_esterilizacion` (`id_estado_esterilizacion`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_paciente_estado_paciente1`
    FOREIGN KEY (`id_estado_paciente`)
    REFERENCES `estado_paciente` (`id_estado_paciente`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `estado_cita`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `estado_cita` (
  `id_estado_cita` INT NOT NULL AUTO_INCREMENT,
  `nombre_estado` NVARCHAR(15) NOT NULL,
  `bloquea_horario` TINYINT NOT NULL DEFAULT 1,
  PRIMARY KEY (`id_estado_cita`),
  UNIQUE INDEX `nombre_estado_UNIQUE` (`nombre_estado` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `usuario`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `usuario` (
  `id_usuario` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `nombre_usuario` VARCHAR(50) NOT NULL,
  `contraseña_hash` VARCHAR(255) NOT NULL,
  `activo` TINYINT NOT NULL,
  `fecha_registro` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `num_identidad_empleado` VARCHAR(13) NOT NULL,
  `id_rol` INT NOT NULL,
  PRIMARY KEY (`id_usuario`),
  UNIQUE INDEX `nombre_usuario_UNIQUE` (`nombre_usuario` ASC) VISIBLE,
  INDEX `fk_usuario_empleado1_idx` (`num_identidad_empleado` ASC) VISIBLE,
  INDEX `fk_usuario_rol1_idx` (`id_rol` ASC) VISIBLE,
  UNIQUE INDEX `id_empleado_UNIQUE` (`num_identidad_empleado` ASC) VISIBLE,
  CONSTRAINT `fk_usuario_empleado1`
    FOREIGN KEY (`num_identidad_empleado`)
    REFERENCES `empleado` (`num_identidad_empleado`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_usuario_rol1`
    FOREIGN KEY (`id_rol`)
    REFERENCES `rol` (`id_rol`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `cita`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `cita` (
  `id_cita` INT NOT NULL AUTO_INCREMENT,
  `fecha_cita` DATE NOT NULL,
  `hora_cita` TIME NOT NULL,
  `duracion_minutos` SMALLINT UNSIGNED NOT NULL DEFAULT 30,
  `motivo` NVARCHAR(100) NOT NULL,
  `fecha_registro` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `observaciones` NVARCHAR(200) NULL,
  `codigo_paciente` VARCHAR(7) NOT NULL,
  `id_veterinario` INT NOT NULL,
  `id_estado_cita` INT NOT NULL,
  `id_usuario` INT UNSIGNED NOT NULL,
  PRIMARY KEY (`id_cita`),
  INDEX `fk_cita_mascota1_idx` (`codigo_paciente` ASC) VISIBLE,
  INDEX `fk_cita_veterinario1_idx` (`id_veterinario` ASC) VISIBLE,
  INDEX `fk_cita_estado_cita1_idx` (`id_estado_cita` ASC) VISIBLE,
  INDEX `fk_cita_usuario1_idx` (`id_usuario` ASC) VISIBLE,
  CONSTRAINT `fk_cita_paciente1`
    FOREIGN KEY (`codigo_paciente`)
    REFERENCES `paciente` (`codigo_paciente`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_cita_veterinario1`
    FOREIGN KEY (`id_veterinario`)
    REFERENCES `veterinario` (`id_veterinario`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_cita_estado_cita1`
    FOREIGN KEY (`id_estado_cita`)
    REFERENCES `estado_cita` (`id_estado_cita`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_cita_usuario1`
    FOREIGN KEY (`id_usuario`)
    REFERENCES `usuario` (`id_usuario`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `servicio`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `servicio` (
  `id_servicio` INT NOT NULL AUTO_INCREMENT,
  `nombre_servicio` NVARCHAR(45) NOT NULL,
  `descripcion` NVARCHAR(100) NULL,
  `precio` DECIMAL(10,2) NOT NULL,
  `estado` TINYINT NOT NULL,
  PRIMARY KEY (`id_servicio`))
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `cita_servicio`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `cita_servicio` (
  `id_cita_servicio` INT NOT NULL AUTO_INCREMENT,
  `cantidad` INT NOT NULL,
  `id_cita` INT NOT NULL,
  `id_servicio` INT NOT NULL,
  PRIMARY KEY (`id_cita_servicio`),
  UNIQUE INDEX `uq_cita_servicio` (`id_cita` ASC, `id_servicio` ASC) VISIBLE,
  INDEX `fk_cita_servicio_servicio1_idx` (`id_servicio` ASC) VISIBLE,
  CONSTRAINT `fk_cita_servicio_cita1`
    FOREIGN KEY (`id_cita`)
    REFERENCES `cita` (`id_cita`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_cita_servicio_servicio1`
    FOREIGN KEY (`id_servicio`)
    REFERENCES `servicio` (`id_servicio`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `consulta`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `consulta` (
  `id_consulta` INT NOT NULL AUTO_INCREMENT,
  `fecha_consulta` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `peso_actual` DECIMAL(5,2) NULL,
  `temperatura` DECIMAL(4,1) NULL,
  `sintomas` TEXT NOT NULL,
  `observaciones` TEXT NULL,
  `id_cita` INT NULL,
  `id_paciente` VARCHAR(7) NOT NULL,
  PRIMARY KEY (`id_consulta`),
  INDEX `fk_consultas_cita1_idx` (`id_cita` ASC) VISIBLE,
  INDEX `fk_consultas_mascota1_idx` (`id_paciente` ASC) VISIBLE,
  UNIQUE INDEX `id_cita_UNIQUE` (`id_cita` ASC) VISIBLE,
  CONSTRAINT `fk_consulta_cita1`
    FOREIGN KEY (`id_cita`)
    REFERENCES `cita` (`id_cita`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_consulta_paciente1`
    FOREIGN KEY (`id_paciente`)
    REFERENCES `paciente` (`codigo_paciente`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `diagnostico`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `diagnostico` (
  `id_diagnostico` INT NOT NULL AUTO_INCREMENT,
  `descripcion` TEXT NOT NULL,
  `tipo_diagnostico` NVARCHAR(50) NULL,
  `id_consulta` INT NOT NULL,
  PRIMARY KEY (`id_diagnostico`),
  INDEX `fk_diagnostico_consulta1_idx` (`id_consulta` ASC) VISIBLE,
  CONSTRAINT `fk_diagnostico_consulta1`
    FOREIGN KEY (`id_consulta`)
    REFERENCES `consulta` (`id_consulta`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `medicamento`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `medicamento` (
  `id_medicamento` INT NOT NULL AUTO_INCREMENT,
  `nombre_medicamento` NVARCHAR(100) NOT NULL,
  `presentacion` NVARCHAR(80) NULL,
  `descripcion` NVARCHAR(200) NULL,
  `fecha_fabricacion` DATE NOT NULL,
  `fecha_vencimiento` DATE NOT NULL,
  PRIMARY KEY (`id_medicamento`),
  UNIQUE INDEX `nombre_medicamento_UNIQUE` (`nombre_medicamento` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `tratamiento_medicamento`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `tratamiento_medicamento` (
  `id_tratamiento_medicamento` INT NOT NULL AUTO_INCREMENT,
  `dosis` NVARCHAR(80) NOT NULL,
  `duracion_dias` INT NOT NULL,
  `frecuencia` NVARCHAR(80) NOT NULL,
  `id_medicamento` INT NOT NULL,
  `consulta_id_consulta` INT NOT NULL,
  PRIMARY KEY (`id_tratamiento_medicamento`),
  INDEX `fk_tratamiento_medicamento_medicamento1_idx` (`id_medicamento` ASC) VISIBLE,
  INDEX `fk_tratamiento_medicamento_consulta1_idx` (`consulta_id_consulta` ASC) VISIBLE,
  CONSTRAINT `fk_tratamiento_medicamento_medicamento1`
    FOREIGN KEY (`id_medicamento`)
    REFERENCES `medicamento` (`id_medicamento`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_tratamiento_medicamento_consulta1`
    FOREIGN KEY (`consulta_id_consulta`)
    REFERENCES `consulta` (`id_consulta`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `vacuna`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `vacuna` (
  `id_vacuna` INT NOT NULL AUTO_INCREMENT,
  `nombre_vacuna` NVARCHAR(100) NOT NULL,
  `descripcion` NVARCHAR(200) NULL,
  PRIMARY KEY (`id_vacuna`))
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `vacunaciones`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `vacunaciones` (
  `id_aplicacion` INT NOT NULL AUTO_INCREMENT,
  `fecha_aplicacion` DATE NOT NULL,
  `proxima_dosis` DATE NULL,
  `lote` VARCHAR(50) NULL,
  `id_paciente` VARCHAR(7) NOT NULL,
  `id_vacuna` INT NOT NULL,
  `id_veterinario` INT NOT NULL,
  `id_consulta` INT NOT NULL,
  PRIMARY KEY (`id_aplicacion`),
  INDEX `fk_vacunaciones_mascota1_idx` (`id_paciente` ASC) VISIBLE,
  INDEX `fk_vacunaciones_vacunas1_idx` (`id_vacuna` ASC) VISIBLE,
  INDEX `fk_vacunaciones_veterinario1_idx` (`id_veterinario` ASC) VISIBLE,
  INDEX `fk_vacunaciones_consultas1_idx` (`id_consulta` ASC) VISIBLE,
  CONSTRAINT `fk_vacunaciones_paciente1`
    FOREIGN KEY (`id_paciente`)
    REFERENCES `paciente` (`codigo_paciente`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_vacunaciones_vacunas1`
    FOREIGN KEY (`id_vacuna`)
    REFERENCES `vacuna` (`id_vacuna`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_vacunaciones_veterinario1`
    FOREIGN KEY (`id_veterinario`)
    REFERENCES `veterinario` (`id_veterinario`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_vacunaciones_consultas1`
    FOREIGN KEY (`id_consulta`)
    REFERENCES `consulta` (`id_consulta`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `metodo_pago`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `metodo_pago` (
  `id_metodo_pago` INT NOT NULL AUTO_INCREMENT,
  `nombre_metodo` NVARCHAR(50) NOT NULL,
  PRIMARY KEY (`id_metodo_pago`),
  UNIQUE INDEX `nombre_metodo_UNIQUE` (`nombre_metodo` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `estado_factura`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `estado_factura` (
  `id_estado_factura` INT NOT NULL AUTO_INCREMENT,
  `descripcion_estado` VARCHAR(30) NOT NULL,
  PRIMARY KEY (`id_estado_factura`),
  UNIQUE INDEX `descripcion_estado_UNIQUE` (`descripcion_estado` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `factura`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `factura` (
  `id_factura` INT NOT NULL AUTO_INCREMENT,
  `fecha_emision` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `subtotal` DECIMAL(10,2) NOT NULL,
  `impuesto` DECIMAL(10,2) NOT NULL,
  `descuento` DECIMAL(10,2) NOT NULL,
  `total` DECIMAL(10,2) NOT NULL,
  `id_cliente` VARCHAR(13) NOT NULL,
  `id_consulta` INT NULL,
  `id_estado_factura` INT NOT NULL,
  `id_metodo_pago` INT NOT NULL,
  PRIMARY KEY (`id_factura`),
  INDEX `fk_factura_propietario1_idx` (`id_cliente` ASC) VISIBLE,
  INDEX `fk_factura_consulta1_idx` (`id_consulta` ASC) VISIBLE,
  INDEX `fk_factura_estado_factura1_idx` (`id_estado_factura` ASC) VISIBLE,
  INDEX `fk_factura_metodo_pago1_idx` (`id_metodo_pago` ASC) VISIBLE,
  CONSTRAINT `fk_factura_cliente1`
    FOREIGN KEY (`id_cliente`)
    REFERENCES `cliente` (`num_identidad_cliente`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_factura_consulta1`
    FOREIGN KEY (`id_consulta`)
    REFERENCES `consulta` (`id_consulta`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_factura_estado_factura1`
    FOREIGN KEY (`id_estado_factura`)
    REFERENCES `estado_factura` (`id_estado_factura`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_factura_metodo_pago1`
    FOREIGN KEY (`id_metodo_pago`)
    REFERENCES `metodo_pago` (`id_metodo_pago`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `horario_veterinario`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `horario_veterinario` (
  `id_horario` INT NOT NULL AUTO_INCREMENT,
  `dias_semana` INT NOT NULL,
  `hora_inicio` TIME NOT NULL,
  `hora_fin` TIME NOT NULL,
  `estado` TINYINT NOT NULL,
  `id_veterinario` INT NOT NULL,
  PRIMARY KEY (`id_horario`),
  INDEX `fk_horario_veterinario_veterinario1_idx` (`id_veterinario` ASC) VISIBLE,
  CONSTRAINT `fk_horario_veterinario_veterinario1`
    FOREIGN KEY (`id_veterinario`)
    REFERENCES `veterinario` (`id_veterinario`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `agenda`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `agenda` (
  `id_agenda` INT NOT NULL AUTO_INCREMENT,
  `fecha_inicio` DATETIME NOT NULL,
  `fecha_fin` DATETIME NOT NULL,
  `motivo` NVARCHAR(200) NOT NULL,
  `estado` TINYINT NOT NULL,
  `id_veterinario` INT NOT NULL,
  PRIMARY KEY (`id_agenda`),
  INDEX `fk_agenda_veterinario1_idx` (`id_veterinario` ASC) VISIBLE,
  CONSTRAINT `fk_agenda_veterinario1`
    FOREIGN KEY (`id_veterinario`)
    REFERENCES `veterinario` (`id_veterinario`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `tipo_item`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `tipo_item` (
  `id_tipo_item` INT NOT NULL AUTO_INCREMENT,
  `item_descripcion` VARCHAR(30) NOT NULL,
  PRIMARY KEY (`id_tipo_item`),
  UNIQUE INDEX `item_descripcion_UNIQUE` (`item_descripcion` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `proveedor`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `proveedor` (
  `id_proveedor` INT NOT NULL AUTO_INCREMENT,
  `nombre_proveedor` NVARCHAR(100) NOT NULL,
  `numero_proveedor` NVARCHAR(25) NOT NULL,
  PRIMARY KEY (`id_proveedor`),
  UNIQUE INDEX `id_proveedor_UNIQUE` (`id_proveedor` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `categoria_producto`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `categoria_producto` (
  `id_categoria_producto` INT NOT NULL AUTO_INCREMENT,
  `nombre_categoria` VARCHAR(60) NOT NULL,
  `descripcion` VARCHAR(200) NOT NULL,
  `estado` TINYINT NOT NULL,
  PRIMARY KEY (`id_categoria_producto`),
  UNIQUE INDEX `id_categoria_producto_UNIQUE` (`id_categoria_producto` ASC) VISIBLE)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `producto`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `producto` (
  `id_producto` INT NOT NULL AUTO_INCREMENT,
  `nombre_producto` NVARCHAR(100) NOT NULL,
  `descripcion` NVARCHAR(255) NULL,
  `tipo_medida` VARCHAR(20) NOT NULL,
  `precio_venta` DECIMAL(10,2) NOT NULL,
  `estado` TINYINT NOT NULL,
  `proveedor_id_proveedor` INT NOT NULL,
  `categoria_producto_id_categoria_producto` INT NOT NULL,
  PRIMARY KEY (`id_producto`),
  INDEX `fk_producto_proveedor1_idx` (`proveedor_id_proveedor` ASC) VISIBLE,
  INDEX `fk_producto_categoria_producto1_idx` (`categoria_producto_id_categoria_producto` ASC) VISIBLE,
  CONSTRAINT `fk_producto_proveedor1`
    FOREIGN KEY (`proveedor_id_proveedor`)
    REFERENCES `proveedor` (`id_proveedor`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_producto_categoria_producto1`
    FOREIGN KEY (`categoria_producto_id_categoria_producto`)
    REFERENCES `categoria_producto` (`id_categoria_producto`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `detalle_factura`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `detalle_factura` (
  `id_detalle_factura` INT NOT NULL AUTO_INCREMENT,
  `cantidad` DECIMAL(5,2) NOT NULL,
  `precio_unitario` DECIMAL(10,2) NOT NULL,
  `subtotal_linea` DECIMAL(12,2) GENERATED ALWAYS AS (cantidad * precio_unitario) VIRTUAL,
  `descuento` DECIMAL(10,2) NOT NULL,
  `impuesto` DECIMAL(10,2) NOT NULL,
  `total_linea` DECIMAL(12,2) GENERATED ALWAYS AS ((cantidad * precio_unitario) - descuento + impuesto),
  `id_tipo_item` INT NOT NULL,
  `id_servicio` INT NULL,
  `id_factura` INT NOT NULL,
  `producto_id_producto` INT NULL,
  PRIMARY KEY (`id_detalle_factura`),
  CONSTRAINT `chk_detalle_factura_un_tipo` CHECK ((`id_servicio` IS NULL) <> (`producto_id_producto` IS NULL)),
  INDEX `fk_detalle_factura_tipo_item1_idx` (`id_tipo_item` ASC) VISIBLE,
  INDEX `fk_detalle_factura_servicio1_idx` (`id_servicio` ASC) VISIBLE,
  INDEX `fk_detalle_factura_factura1_idx` (`id_factura` ASC) VISIBLE,
  INDEX `fk_detalle_factura_producto1_idx` (`producto_id_producto` ASC) VISIBLE,
  CONSTRAINT `fk_detalle_factura_tipo_item1`
    FOREIGN KEY (`id_tipo_item`)
    REFERENCES `tipo_item` (`id_tipo_item`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_detalle_factura_servicio1`
    FOREIGN KEY (`id_servicio`)
    REFERENCES `servicio` (`id_servicio`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_detalle_factura_factura1`
    FOREIGN KEY (`id_factura`)
    REFERENCES `factura` (`id_factura`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION,
  CONSTRAINT `fk_detalle_factura_producto1`
    FOREIGN KEY (`producto_id_producto`)
    REFERENCES `producto` (`id_producto`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


-- -----------------------------------------------------
-- Table `stock_almacen`
-- -----------------------------------------------------
CREATE TABLE IF NOT EXISTS `stock_almacen` (
  `id_stock_almacen` INT NOT NULL AUTO_INCREMENT,
  `cantidad_actual` INT NOT NULL,
  `fecha_actualizacion` DATETIME NOT NULL,
  `stock_minimo` DECIMAL(10,2) NOT NULL,
  `stock_maximo` DECIMAL(10,2) NOT NULL,
  `producto_id_producto` INT NOT NULL,
  PRIMARY KEY (`id_stock_almacen`),
  UNIQUE INDEX `uq_stock_producto` (`producto_id_producto` ASC) VISIBLE,
  CONSTRAINT `fk_stock_almacen_producto1`
    FOREIGN KEY (`producto_id_producto`)
    REFERENCES `producto` (`id_producto`)
    ON DELETE NO ACTION
    ON UPDATE NO ACTION)
ENGINE = InnoDB;


SET SQL_MODE=@OLD_SQL_MODE;
SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS;
SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS;

-- Tablas del módulo de Cierre de Caja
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

-- ============================================================================
-- SECCIÓN 2: MIGRACIONES IDEMPOTENTES DE ESQUEMA
-- ============================================================================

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

-- Columna ruta_imagen en producto (si no existe)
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

-- Columna ruta_imagen en medicamento (si no existe)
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

-- Ampliación de raza.nombre_raza de VARCHAR(30) a VARCHAR(60) sin perder datos
ALTER TABLE `raza`
    MODIFY COLUMN `nombre_raza` VARCHAR(60) NOT NULL;

-- Vinculación obligatoria de factura con cierre_caja (`id_cierre`) y usuario responsable (`id_usuario`)
DROP PROCEDURE IF EXISTS `sp_migrar_factura_caja_y_usuario`;
DELIMITER $$
CREATE PROCEDURE `sp_migrar_factura_caja_y_usuario`()
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = 'factura'
          AND COLUMN_NAME = 'id_cierre'
    ) THEN
        ALTER TABLE `factura`
            ADD COLUMN `id_cierre` INT NULL DEFAULT NULL AFTER `id_metodo_pago`,
            ADD INDEX `idx_factura_id_cierre` (`id_cierre` ASC),
            ADD CONSTRAINT `fk_factura_cierre_caja`
                FOREIGN KEY (`id_cierre`)
                REFERENCES `cierre_caja` (`id_cierre`)
                ON DELETE NO ACTION
                ON UPDATE NO ACTION;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = 'factura'
          AND COLUMN_NAME = 'id_usuario'
    ) THEN
        ALTER TABLE `factura`
            ADD COLUMN `id_usuario` INT UNSIGNED NULL DEFAULT NULL AFTER `id_cierre`,
            ADD INDEX `idx_factura_id_usuario` (`id_usuario` ASC),
            ADD CONSTRAINT `fk_factura_usuario`
                FOREIGN KEY (`id_usuario`)
                REFERENCES `usuario` (`id_usuario`)
                ON DELETE NO ACTION
                ON UPDATE NO ACTION;
    END IF;
END$$
DELIMITER ;
CALL `sp_migrar_factura_caja_y_usuario`();
DROP PROCEDURE IF EXISTS `sp_migrar_factura_caja_y_usuario`;

-- ============================================================================
-- SECCIÓN 3: TRIGGERS DE VALIDACIÓN DE HORARIOS EN CITAS Y CAJA EN FACTURACIÓN
-- ============================================================================

-- Actualización de Triggers de `cita` para respetar el eliminado lógico
-- ============================================================================
DROP TRIGGER IF EXISTS `bi_cita_evitar_horario_duplicado`;
DROP TRIGGER IF EXISTS `bu_cita_evitar_horario_duplicado`;

DELIMITER $$

CREATE TRIGGER `bi_cita_evitar_horario_duplicado`
BEFORE INSERT ON `cita`
FOR EACH ROW
BEGIN
    IF NEW.`duracion_minutos` = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La duración de la cita debe ser mayor que cero.';
    END IF;
    IF NEW.`activo` = 1 AND EXISTS (
        SELECT 1
        FROM `estado_cita` AS estado_nuevo
        WHERE estado_nuevo.`id_estado_cita` = NEW.`id_estado_cita`
          AND estado_nuevo.`bloquea_horario` = 1
    ) AND EXISTS (
        SELECT 1
        FROM `cita` AS cita_existente
        INNER JOIN `estado_cita` AS estado_existente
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

CREATE TRIGGER `bu_cita_evitar_horario_duplicado`
BEFORE UPDATE ON `cita`
FOR EACH ROW
BEGIN
    IF NEW.`duracion_minutos` = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La duración de la cita debe ser mayor que cero.';
    END IF;
    IF NEW.`activo` = 1 AND EXISTS (
        SELECT 1
        FROM `estado_cita` AS estado_nuevo
        WHERE estado_nuevo.`id_estado_cita` = NEW.`id_estado_cita`
          AND estado_nuevo.`bloquea_horario` = 1
    ) AND EXISTS (
        SELECT 1
        FROM `cita` AS cita_existente
        INNER JOIN `estado_cita` AS estado_existente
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

-- Triggers de integridad obligatoria entre Facturación y Apertura/Cierre de Caja
DROP TRIGGER IF EXISTS `bi_cierre_caja_una_abierta_por_usuario`$$
CREATE TRIGGER `bi_cierre_caja_una_abierta_por_usuario`
BEFORE INSERT ON `cierre_caja`
FOR EACH ROW
BEGIN
    IF NEW.`estado_caja` = 'ABIERTA' AND NEW.`activo` = 1 AND EXISTS (
        SELECT 1
        FROM `cierre_caja`
        WHERE `id_usuario` = NEW.`id_usuario`
          AND `estado_caja` = 'ABIERTA'
          AND `activo` = 1
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El usuario ya tiene una apertura de caja activa. Cierre la caja actual antes de abrir una nueva.';
    END IF;
END$$

DROP TRIGGER IF EXISTS `bi_factura_requiere_caja_abierta`$$
CREATE TRIGGER `bi_factura_requiere_caja_abierta`
BEFORE INSERT ON `factura`
FOR EACH ROW
BEGIN
    IF NEW.`id_cierre` IS NULL OR NEW.`id_usuario` IS NULL OR NOT EXISTS (
        SELECT 1
        FROM `cierre_caja`
        WHERE `id_cierre` = NEW.`id_cierre`
          AND `id_usuario` = NEW.`id_usuario`
          AND `estado_caja` = 'ABIERTA'
          AND `activo` = 1
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No puedes realizar operaciones de facturación sin haber realizado la apertura de caja.';
    END IF;
END$$

DROP TRIGGER IF EXISTS `bu_factura_no_modificar_caja_cerrada`$$
CREATE TRIGGER `bu_factura_no_modificar_caja_cerrada`
BEFORE UPDATE ON `factura`
FOR EACH ROW
BEGIN
    IF OLD.`id_cierre` IS NOT NULL AND EXISTS (
        SELECT 1
        FROM `cierre_caja`
        WHERE `id_cierre` = OLD.`id_cierre`
          AND `estado_caja` <> 'ABIERTA'
    ) THEN
        IF NEW.`id_estado_factura` <> OLD.`id_estado_factura`
           OR NEW.`id_metodo_pago` <> OLD.`id_metodo_pago`
           OR NEW.`subtotal` <> OLD.`subtotal`
           OR NEW.`impuesto` <> OLD.`impuesto`
           OR NEW.`descuento` <> OLD.`descuento`
           OR NEW.`total` <> OLD.`total`
           OR COALESCE(NEW.`id_cierre`, 0) <> COALESCE(OLD.`id_cierre`, 0) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'No se pueden registrar nuevos pagos ni modificar facturas de una caja cerrada.';
        END IF;
    END IF;
END$$

DELIMITER ;

-- ============================================================================
-- SECCIÓN 4.1: PROCEDIMIENTOS ALMACENADOS — CATÁLOGOS (85 procedimientos)
-- ============================================================================
DELIMITER $$

DROP PROCEDURE IF EXISTS `sp_rol_listar`$$
CREATE PROCEDURE `sp_rol_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_rol, nombre, descripcion_rol, activo
    FROM rol
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_rol ASC;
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

DROP PROCEDURE IF EXISTS `sp_tipo_empleado_listar`$$
CREATE PROCEDURE `sp_tipo_empleado_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_tipo_empleado, nombre_tipo_empleado, activo
    FROM tipo_empleado
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_tipo_empleado ASC;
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

DROP PROCEDURE IF EXISTS `sp_especialidad_listar`$$
CREATE PROCEDURE `sp_especialidad_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_especialidad, nombre_especialidad, descripcion_especialidad, activo
    FROM especialidad
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_especialidad ASC;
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

DROP PROCEDURE IF EXISTS `sp_especie_listar`$$
CREATE PROCEDURE `sp_especie_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_especie, nombre_especie, activo
    FROM especie
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_especie ASC;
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

DROP PROCEDURE IF EXISTS `sp_raza_listar`$$
CREATE PROCEDURE `sp_raza_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT r.id_raza, r.nombre_raza, r.id_especie, e.nombre_especie, r.activo
    FROM raza r
    INNER JOIN especie e ON e.id_especie = r.id_especie
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR r.activo = 1
    ORDER BY e.id_especie ASC, r.nombre_raza ASC, r.id_raza ASC;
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

DROP PROCEDURE IF EXISTS `sp_sexo_listar`$$
CREATE PROCEDURE `sp_sexo_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_sexo, nombre_sexo, activo
    FROM sexo
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_sexo ASC;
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

DROP PROCEDURE IF EXISTS `sp_color_listar`$$
CREATE PROCEDURE `sp_color_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_color, nombre_color, activo
    FROM color
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_color ASC;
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

DROP PROCEDURE IF EXISTS `sp_estado_esterilizacion_listar`$$
CREATE PROCEDURE `sp_estado_esterilizacion_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_estado_esterilizacion, nombre_estado_esterilizacion, activo
    FROM estado_esterilizacion
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_estado_esterilizacion ASC;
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

DROP PROCEDURE IF EXISTS `sp_estado_paciente_listar`$$
CREATE PROCEDURE `sp_estado_paciente_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_estado_paciente, nombre_estado_paciente, activo
    FROM estado_paciente
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_estado_paciente ASC;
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

DROP PROCEDURE IF EXISTS `sp_estado_cita_listar`$$
CREATE PROCEDURE `sp_estado_cita_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_estado_cita, nombre_estado, bloquea_horario, activo
    FROM estado_cita
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_estado_cita ASC;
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

DROP PROCEDURE IF EXISTS `sp_metodo_pago_listar`$$
CREATE PROCEDURE `sp_metodo_pago_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_metodo_pago, nombre_metodo, activo
    FROM metodo_pago
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_metodo_pago ASC;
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

DROP PROCEDURE IF EXISTS `sp_estado_factura_listar`$$
CREATE PROCEDURE `sp_estado_factura_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_estado_factura, descripcion_estado, activo
    FROM estado_factura
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_estado_factura ASC;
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

DROP PROCEDURE IF EXISTS `sp_tipo_item_listar`$$
CREATE PROCEDURE `sp_tipo_item_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_tipo_item, item_descripcion, activo
    FROM tipo_item
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_tipo_item ASC;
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

DROP PROCEDURE IF EXISTS `sp_categoria_producto_listar`$$
CREATE PROCEDURE `sp_categoria_producto_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_categoria_producto, nombre_categoria, descripcion, estado
    FROM categoria_producto
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR estado = 1
    ORDER BY id_categoria_producto ASC;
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
-- SECCIÓN 4.2: PROCEDIMIENTOS ALMACENADOS — PERSONAL, CLIENTES, PACIENTES Y AUTENTICACIÓN (50 procedimientos)
-- ============================================================================
DELIMITER $$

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
-- SECCIÓN 4.3: PROCEDIMIENTOS ALMACENADOS — CLÍNICA (CITAS, CONSULTAS, MEDICAMENTOS, VACUNAS Y SERVICIOS) (64 procedimientos)
-- ============================================================================
DELIMITER $$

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

DROP PROCEDURE IF EXISTS `sp_servicio_listar`$$
CREATE PROCEDURE `sp_servicio_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_servicio, nombre_servicio, descripcion, precio, estado
    FROM servicio
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR estado = 1
    ORDER BY id_servicio ASC;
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

DROP PROCEDURE IF EXISTS `sp_vacuna_listar`$$
CREATE PROCEDURE `sp_vacuna_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_vacuna, nombre_vacuna, descripcion, activo
    FROM vacuna
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_vacuna ASC;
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

DELIMITER ;

-- ============================================================================
-- SECCIÓN 4.4: PROCEDIMIENTOS ALMACENADOS — INVENTARIO, FACTURACIÓN Y DASHBOARD (43 procedimientos)
-- ============================================================================
DELIMITER $$

DROP PROCEDURE IF EXISTS `sp_proveedor_listar`$$
CREATE PROCEDURE `sp_proveedor_listar`(IN p_incluir_inactivos TINYINT)
BEGIN
    SELECT id_proveedor, nombre_proveedor, numero_proveedor, activo
    FROM proveedor
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR activo = 1
    ORDER BY id_proveedor ASC;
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
    ORDER BY pr.id_producto ASC;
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

DROP PROCEDURE IF EXISTS `sp_factura_recalcular_totales`$$
CREATE PROCEDURE `sp_factura_recalcular_totales`(IN p_id_factura INT)
BEGIN
    DECLARE v_subtotal DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_descuento DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_impuesto DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_total DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_id_cierre INT DEFAULT NULL;

    SELECT id_cierre INTO v_id_cierre
    FROM factura
    WHERE id_factura = p_id_factura;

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

    IF v_id_cierre IS NOT NULL THEN
        CALL sp_cierre_caja_sincronizar_acumulados(v_id_cierre);
    END IF;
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
        f.id_cierre,
        f.id_usuario,
        u.nombre_usuario AS usuario_responsable,
        cc.estado_caja,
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
    LEFT JOIN usuario u ON u.id_usuario = f.id_usuario
    LEFT JOIN cierre_caja cc ON cc.id_cierre = f.id_cierre
    WHERE COALESCE(p_incluir_inactivos, 0) = 1 OR f.activo = 1
    ORDER BY f.id_factura ASC;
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
        f.id_cierre,
        f.id_usuario,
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
        f.id_cierre,
        f.id_usuario,
        u.nombre_usuario AS usuario_responsable,
        cc.estado_caja,
        f.activo
    FROM factura f
    INNER JOIN cliente c ON c.num_identidad_cliente = f.id_cliente
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    INNER JOIN metodo_pago mp ON mp.id_metodo_pago = f.id_metodo_pago
    LEFT JOIN usuario u ON u.id_usuario = f.id_usuario
    LEFT JOIN cierre_caja cc ON cc.id_cierre = f.id_cierre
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
    IN p_id_usuario INT UNSIGNED,
    OUT p_id_generado INT
)
BEGIN
    DECLARE v_id_cierre INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF p_id_usuario IS NULL OR NOT EXISTS (SELECT 1 FROM usuario WHERE id_usuario = p_id_usuario AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario responsable no existe o está inactivo.';
    END IF;

    SELECT id_cierre INTO v_id_cierre
    FROM cierre_caja
    WHERE id_usuario = p_id_usuario
      AND estado_caja = 'ABIERTA'
      AND activo = 1
    ORDER BY id_cierre DESC
    LIMIT 1
    FOR UPDATE;

    IF v_id_cierre IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No puedes realizar operaciones de facturación sin haber realizado la apertura de caja.';
    END IF;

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
        id_cliente, id_consulta, id_estado_factura, id_metodo_pago,
        id_cierre, id_usuario, activo
    ) VALUES (
        COALESCE(p_subtotal, 0.00), COALESCE(p_impuesto, 0.00),
        COALESCE(p_descuento, 0.00), COALESCE(p_total, 0.00),
        p_id_cliente, p_id_consulta, p_id_estado_factura, p_id_metodo_pago,
        v_id_cierre, p_id_usuario, 1
    );

    SET p_id_generado = LAST_INSERT_ID();
    CALL sp_cierre_caja_sincronizar_acumulados(v_id_cierre);
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS `sp_factura_actualizar`$$
CREATE PROCEDURE `sp_factura_actualizar`(
    IN p_id_factura INT,
    IN p_id_estado_factura INT,
    IN p_id_metodo_pago INT,
    IN p_id_consulta INT,
    IN p_id_usuario INT UNSIGNED
)
BEGIN
    DECLARE v_activo TINYINT DEFAULT NULL;
    DECLARE v_id_cliente VARCHAR(13);
    DECLARE v_id_cierre_factura INT DEFAULT NULL;
    DECLARE v_estado_caja_factura VARCHAR(10) DEFAULT NULL;
    DECLARE v_id_cierre_abierto INT DEFAULT NULL;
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

    IF p_id_usuario IS NULL OR NOT EXISTS (SELECT 1 FROM usuario WHERE id_usuario = p_id_usuario AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario responsable no existe o está inactivo.';
    END IF;

    SELECT id_cierre INTO v_id_cierre_abierto
    FROM cierre_caja
    WHERE id_usuario = p_id_usuario
      AND estado_caja = 'ABIERTA'
      AND activo = 1
    ORDER BY id_cierre DESC
    LIMIT 1
    FOR UPDATE;

    IF v_id_cierre_abierto IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No puedes realizar operaciones de facturación sin haber realizado la apertura de caja.';
    END IF;

    SELECT f.activo, f.id_cliente, f.id_cierre, cc.estado_caja, ef.descripcion_estado
    INTO v_activo, v_id_cliente, v_id_cierre_factura, v_estado_caja_factura, v_estado_anterior
    FROM factura f
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    LEFT JOIN cierre_caja cc ON cc.id_cierre = f.id_cierre
    WHERE f.id_factura = p_id_factura
    FOR UPDATE;

    IF v_activo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La factura no existe.';
    END IF;
    IF v_id_cierre_factura IS NOT NULL AND v_estado_caja_factura <> 'ABIERTA' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se pueden registrar nuevos pagos ni modificar facturas de una caja cerrada.';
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
        id_consulta = p_id_consulta,
        id_cierre = COALESCE(id_cierre, v_id_cierre_abierto),
        id_usuario = COALESCE(id_usuario, p_id_usuario)
    WHERE id_factura = p_id_factura;

    CALL sp_cierre_caja_sincronizar_acumulados(COALESCE(v_id_cierre_factura, v_id_cierre_abierto));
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
    DECLARE v_id_cierre INT DEFAULT NULL;
    DECLARE v_estado_caja VARCHAR(10) DEFAULT NULL;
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

    SELECT f.activo, ef.descripcion_estado, f.id_cierre, cc.estado_caja
    INTO v_factura_activa, v_estado_factura, v_id_cierre, v_estado_caja
    FROM factura f
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    LEFT JOIN cierre_caja cc ON cc.id_cierre = f.id_cierre
    WHERE f.id_factura = p_id_factura
    FOR UPDATE;

    IF v_factura_activa IS NULL OR v_factura_activa = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La factura no existe o está inactiva.';
    END IF;
    IF LOWER(v_estado_factura) LIKE '%anulad%' OR LOWER(v_estado_factura) LIKE '%cancel%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden modificar los detalles de una factura anulada.';
    END IF;
    IF v_id_cierre IS NULL OR v_estado_caja <> 'ABIERTA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden modificar los detalles de una factura sin caja abierta activa.';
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
    DECLARE v_id_cierre INT DEFAULT NULL;
    DECLARE v_estado_caja VARCHAR(10) DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT df.id_factura, df.cantidad, df.producto_id_producto, df.activo, f.activo, ef.descripcion_estado, f.id_cierre, cc.estado_caja
    INTO v_id_factura, v_cantidad_anterior, v_id_producto, v_activo, v_factura_activa, v_estado_factura, v_id_cierre, v_estado_caja
    FROM detalle_factura df
    INNER JOIN factura f ON f.id_factura = df.id_factura
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    LEFT JOIN cierre_caja cc ON cc.id_cierre = f.id_cierre
    WHERE df.id_detalle_factura = p_id_detalle_factura
    FOR UPDATE;

    IF v_id_factura IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El detalle de factura no existe.';
    END IF;
    IF v_factura_activa = 0 OR LOWER(v_estado_factura) LIKE '%anulad%' OR LOWER(v_estado_factura) LIKE '%cancel%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden modificar los detalles de una factura inactiva o anulada.';
    END IF;
    IF v_id_cierre IS NULL OR v_estado_caja <> 'ABIERTA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden modificar los detalles de una factura sin caja abierta activa.';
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
    DECLARE v_id_cierre INT DEFAULT NULL;
    DECLARE v_estado_caja VARCHAR(10) DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT df.id_factura, df.producto_id_producto, df.cantidad, df.activo, f.activo, ef.descripcion_estado, f.id_cierre, cc.estado_caja
    INTO v_id_factura, v_id_producto, v_cantidad, v_activo, v_factura_activa, v_estado_factura, v_id_cierre, v_estado_caja
    FROM detalle_factura df
    INNER JOIN factura f ON f.id_factura = df.id_factura
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    LEFT JOIN cierre_caja cc ON cc.id_cierre = f.id_cierre
    WHERE df.id_detalle_factura = p_id_detalle_factura
    FOR UPDATE;

    IF v_id_factura IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El detalle de factura no existe.';
    END IF;
    IF v_factura_activa = 0 OR LOWER(v_estado_factura) LIKE '%anulad%' OR LOWER(v_estado_factura) LIKE '%cancel%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden modificar los detalles de una factura inactiva o anulada.';
    END IF;
    IF v_id_cierre IS NULL OR v_estado_caja <> 'ABIERTA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden modificar los detalles de una factura sin caja abierta activa.';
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
    DECLARE v_id_cierre INT DEFAULT NULL;
    DECLARE v_estado_caja VARCHAR(10) DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT df.id_factura, df.producto_id_producto, df.cantidad, df.activo, f.activo, ef.descripcion_estado, f.id_cierre, cc.estado_caja
    INTO v_id_factura, v_id_producto, v_cantidad, v_activo, v_factura_activa, v_estado_factura, v_id_cierre, v_estado_caja
    FROM detalle_factura df
    INNER JOIN factura f ON f.id_factura = df.id_factura
    INNER JOIN estado_factura ef ON ef.id_estado_factura = f.id_estado_factura
    LEFT JOIN cierre_caja cc ON cc.id_cierre = f.id_cierre
    WHERE df.id_detalle_factura = p_id_detalle_factura
    FOR UPDATE;

    IF v_id_factura IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El detalle de factura no existe.';
    END IF;
    IF v_factura_activa = 0 OR LOWER(v_estado_factura) LIKE '%anulad%' OR LOWER(v_estado_factura) LIKE '%cancel%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden modificar los detalles de una factura inactiva o anulada.';
    END IF;
    IF v_id_cierre IS NULL OR v_estado_caja <> 'ABIERTA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden modificar los detalles de una factura sin caja abierta activa.';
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
-- SECCIÓN 4.5: PROCEDIMIENTOS ALMACENADOS — MÓDULO DE CIERRE DE CAJA (11 procedimientos)
-- ============================================================================
DELIMITER $$

DROP PROCEDURE IF EXISTS `sp_cierre_caja_sincronizar_acumulados`$$
CREATE PROCEDURE `sp_cierre_caja_sincronizar_acumulados`(IN p_id_cierre INT)
BEGIN
    DECLARE v_saldo_inicial DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_estado VARCHAR(10) DEFAULT NULL;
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

    SELECT saldo_inicial, estado_caja
    INTO v_saldo_inicial, v_estado
    FROM cierre_caja
    WHERE id_cierre = p_id_cierre AND activo = 1;

    IF v_estado = 'ABIERTA' THEN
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
          AND f.id_cierre = p_id_cierre;

        SELECT
            COALESCE(SUM(CASE WHEN tipo_movimiento = 'ENTRADA' THEN monto ELSE 0.00 END), 0.00),
            COALESCE(SUM(CASE WHEN tipo_movimiento = 'SALIDA' THEN monto ELSE 0.00 END), 0.00)
        INTO v_entradas, v_salidas
        FROM movimiento_caja
        WHERE id_cierre = p_id_cierre AND activo = 1;

        UPDATE cierre_caja
        SET total_facturas = v_total_fac,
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
            efectivo_esperado = (v_saldo_inicial + v_efectivo + v_entradas - v_salidas)
        WHERE id_cierre = p_id_cierre;
    END IF;
END$$

DROP PROCEDURE IF EXISTS `sp_cierre_caja_abrir`$$
CREATE PROCEDURE `sp_cierre_caja_abrir`(
    IN p_id_usuario INT UNSIGNED,
    IN p_saldo_inicial DECIMAL(10,2),
    IN p_observaciones TEXT,
    OUT p_id_generado INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF p_saldo_inicial IS NULL OR p_saldo_inicial < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El saldo inicial de caja debe ser mayor o igual a cero.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM usuario WHERE id_usuario = p_id_usuario AND activo = 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario responsable no existe o está inactivo.';
    END IF;
    IF EXISTS (
        SELECT 1 FROM cierre_caja
        WHERE id_usuario = p_id_usuario
          AND estado_caja = 'ABIERTA'
          AND activo = 1
        FOR UPDATE
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya tienes una caja abierta activa. Cierra tu caja actual antes de abrir una nueva.';
    END IF;

    INSERT INTO cierre_caja (
        fecha_apertura, id_usuario, saldo_inicial, efectivo_esperado,
        observaciones, estado_caja, activo
    ) VALUES (
        NOW(), p_id_usuario, p_saldo_inicial, p_saldo_inicial,
        NULLIF(TRIM(p_observaciones), ''), 'ABIERTA', 1
    );

    SET p_id_generado = LAST_INSERT_ID();
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS `sp_cierre_caja_calcular_resumen`$$
CREATE PROCEDURE `sp_cierre_caja_calcular_resumen`(IN p_id_cierre INT)
BEGIN
    DECLARE v_estado VARCHAR(10);

    SELECT estado_caja INTO v_estado
    FROM cierre_caja
    WHERE id_cierre = p_id_cierre AND activo = 1;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cierre de caja especificado no existe.';
    END IF;

    IF v_estado = 'ABIERTA' THEN
        CALL sp_cierre_caja_sincronizar_acumulados(p_id_cierre);
    END IF;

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
END$$

DROP PROCEDURE IF EXISTS `sp_cierre_caja_obtener_abierto`$$
CREATE PROCEDURE `sp_cierre_caja_obtener_abierto`(IN p_id_usuario INT UNSIGNED)
BEGIN
    DECLARE v_id_abierto INT DEFAULT NULL;

    SELECT id_cierre INTO v_id_abierto
    FROM cierre_caja
    WHERE id_usuario = p_id_usuario
      AND estado_caja = 'ABIERTA'
      AND activo = 1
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
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT estado_caja INTO v_estado
    FROM cierre_caja
    WHERE id_cierre = p_id_cierre AND activo = 1
    FOR UPDATE;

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
    CALL sp_cierre_caja_sincronizar_acumulados(p_id_cierre);
    COMMIT;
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
    DECLARE v_estado VARCHAR(10);
    DECLARE v_esperado DECIMAL(10,2) DEFAULT 0.00;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT estado_caja INTO v_estado
    FROM cierre_caja
    WHERE id_cierre = p_id_cierre AND activo = 1
    FOR UPDATE;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cierre de caja no existe.';
    END IF;
    IF v_estado <> 'ABIERTA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Esta caja ya fue cerrada y no puede modificarse directamente.';
    END IF;
    IF p_efectivo_contado IS NULL OR p_efectivo_contado < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El efectivo contado debe ser mayor o igual a cero.';
    END IF;

    -- Recalcular acumulados finales vinculados a esta sesión de caja antes de congelarla
    CALL sp_cierre_caja_sincronizar_acumulados(p_id_cierre);

    SELECT efectivo_esperado INTO v_esperado
    FROM cierre_caja
    WHERE id_cierre = p_id_cierre;

    UPDATE cierre_caja
    SET fecha_cierre = NOW(),
        efectivo_contado = p_efectivo_contado,
        diferencia = (p_efectivo_contado - v_esperado),
        observaciones = COALESCE(NULLIF(TRIM(p_observaciones), ''), observaciones),
        estado_caja = 'CERRADA'
    WHERE id_cierre = p_id_cierre;

    COMMIT;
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
      AND (
          f.id_cierre = p_id_cierre
          OR (f.id_cierre IS NULL AND f.fecha_emision >= v_apertura AND f.fecha_emision <= v_cierre)
      )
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

-- ============================================================================
-- SECCIÓN 5.1: DATOS SEMILLA INICIALES (IDEMPOTENTE)
-- ============================================================================

INSERT IGNORE INTO rol (nombre, descripcion_rol, activo) VALUES
('ADMIN', 'Administrador general del sistema VetCare', 1),
('VETERINARIO', 'Médico veterinario con acceso clínico', 1),
('RECEPCION', 'Recepción, agenda de citas y facturación', 1);

INSERT IGNORE INTO tipo_empleado (nombre_tipo_empleado, activo) VALUES
('Administrador', 1),
('Médico Veterinario', 1),
('Recepcionista', 1),
('Asistente Clínico', 1);

INSERT IGNORE INTO especialidad (nombre_especialidad, descripcion_especialidad, activo) VALUES
('Medicina General', 'Atención preventiva, vacunas y consultas generales', 1),
('Cirugía Veterinaria', 'Procedimientos quirúrgicos menores y mayores', 1),
('Dermatología', 'Diagnóstico y tratamiento de afecciones de piel', 1);

INSERT IGNORE INTO especie (nombre_especie, activo) VALUES
('Canino', 1),
('Felino', 1),
('Ave', 1),
('Conejo', 1);

INSERT INTO raza (nombre_raza, id_especie, activo)
SELECT 'Labrador Retriever', e.id_especie, 1 FROM especie e WHERE e.nombre_especie = 'Canino'
  AND NOT EXISTS (SELECT 1 FROM raza r WHERE r.nombre_raza = 'Labrador Retriever' AND r.id_especie = e.id_especie);
INSERT INTO raza (nombre_raza, id_especie, activo)
SELECT 'Pastor Alemán', e.id_especie, 1 FROM especie e WHERE e.nombre_especie = 'Canino'
  AND NOT EXISTS (SELECT 1 FROM raza r WHERE r.nombre_raza = 'Pastor Alemán' AND r.id_especie = e.id_especie);
INSERT INTO raza (nombre_raza, id_especie, activo)
SELECT 'Mestizo Canino', e.id_especie, 1 FROM especie e WHERE e.nombre_especie = 'Canino'
  AND NOT EXISTS (SELECT 1 FROM raza r WHERE r.nombre_raza = 'Mestizo Canino' AND r.id_especie = e.id_especie);
INSERT INTO raza (nombre_raza, id_especie, activo)
SELECT 'Siamés', e.id_especie, 1 FROM especie e WHERE e.nombre_especie = 'Felino'
  AND NOT EXISTS (SELECT 1 FROM raza r WHERE r.nombre_raza = 'Siamés' AND r.id_especie = e.id_especie);
INSERT INTO raza (nombre_raza, id_especie, activo)
SELECT 'Persa', e.id_especie, 1 FROM especie e WHERE e.nombre_especie = 'Felino'
  AND NOT EXISTS (SELECT 1 FROM raza r WHERE r.nombre_raza = 'Persa' AND r.id_especie = e.id_especie);
INSERT INTO raza (nombre_raza, id_especie, activo)
SELECT 'Periquito', e.id_especie, 1 FROM especie e WHERE e.nombre_especie = 'Ave'
  AND NOT EXISTS (SELECT 1 FROM raza r WHERE r.nombre_raza = 'Periquito' AND r.id_especie = e.id_especie);
INSERT INTO raza (nombre_raza, id_especie, activo)
SELECT 'Cabeza de León', e.id_especie, 1 FROM especie e WHERE e.nombre_especie = 'Conejo'
  AND NOT EXISTS (SELECT 1 FROM raza r WHERE r.nombre_raza = 'Cabeza de León' AND r.id_especie = e.id_especie);

INSERT IGNORE INTO sexo (nombre_sexo, activo) VALUES ('Macho', 1), ('Hembra', 1);
INSERT IGNORE INTO color (nombre_color, activo) VALUES ('Dorado', 1), ('Negro', 1), ('Blanco', 1), ('Café', 1), ('Atigrado', 1);
INSERT IGNORE INTO estado_esterilizacion (nombre_estado_esterilizacion, activo) VALUES ('Esterilizado', 1), ('No Esterilizado', 1);
INSERT IGNORE INTO estado_paciente (nombre_estado_paciente, activo) VALUES ('Saludable', 1), ('En Tratamiento', 1), ('En Observación', 1);

INSERT IGNORE INTO estado_cita (nombre_estado, bloquea_horario, activo) VALUES
('Pendiente', 1, 1),
('Confirmada', 1, 1),
('Completada', 0, 1),
('Cancelada', 0, 1);

INSERT IGNORE INTO metodo_pago (nombre_metodo, activo) VALUES
('Efectivo', 1),
('Tarjeta de Crédito/Débito', 1),
('Transferencia Bancaria', 1);

INSERT IGNORE INTO estado_factura (descripcion_estado, activo) VALUES
('Pagada', 1),
('Pendiente', 1),
('Anulada', 1);

INSERT IGNORE INTO tipo_item (item_descripcion, activo) VALUES
('Servicio', 1),
('Producto', 1);

INSERT INTO categoria_producto (nombre_categoria, descripcion, estado)
SELECT 'Alimentos', 'Concentrados y dietas medicadas', 1
WHERE NOT EXISTS (SELECT 1 FROM categoria_producto WHERE nombre_categoria = 'Alimentos');
INSERT INTO categoria_producto (nombre_categoria, descripcion, estado)
SELECT 'Higiene y Cuidado', 'Shampoos, cepillos y antipulgas', 1
WHERE NOT EXISTS (SELECT 1 FROM categoria_producto WHERE nombre_categoria = 'Higiene y Cuidado');
INSERT INTO categoria_producto (nombre_categoria, descripcion, estado)
SELECT 'Farmacia', 'Suplementos y productos veterinarios', 1
WHERE NOT EXISTS (SELECT 1 FROM categoria_producto WHERE nombre_categoria = 'Farmacia');

INSERT INTO proveedor (nombre_proveedor, numero_proveedor, activo)
SELECT 'Distribuidora VetHN', '2234-5678', 1
WHERE NOT EXISTS (SELECT 1 FROM proveedor WHERE nombre_proveedor = 'Distribuidora VetHN');
INSERT INTO proveedor (nombre_proveedor, numero_proveedor, activo)
SELECT 'FarmaPet Centroamérica', '2290-1122', 1
WHERE NOT EXISTS (SELECT 1 FROM proveedor WHERE nombre_proveedor = 'FarmaPet Centroamérica');

INSERT IGNORE INTO medicamento (nombre_medicamento, presentacion, descripcion, fecha_fabricacion, fecha_vencimiento, activo) VALUES
('Amoxicilina Vet 250mg', 'Tabletas x 10', 'Antibiótico de amplio espectro', '2026-01-15', '2028-01-15', 1),
('Meloxicam 1.5mg/ml', 'Suspensión Oral 30ml', 'Antiinflamatorio no esteroideo', '2026-02-10', '2028-02-10', 1);

INSERT INTO vacuna (nombre_vacuna, descripcion, activo)
SELECT 'Antirrábica', 'Vacuna anual contra la rabia', 1
WHERE NOT EXISTS (SELECT 1 FROM vacuna WHERE nombre_vacuna = 'Antirrábica');
INSERT INTO vacuna (nombre_vacuna, descripcion, activo)
SELECT 'Quíntuple Canina', 'Protección contra parvovirus, moquillo y más', 1
WHERE NOT EXISTS (SELECT 1 FROM vacuna WHERE nombre_vacuna = 'Quíntuple Canina');

-- 2. Personal, Veterinario y Usuario Administrador (Usuario: admin | Contraseña: admin123)
INSERT IGNORE INTO empleado (num_identidad_empleado, nombre_empleado, apellido_empleado, telefono_empleado, correo_electronico_empleado, estado, id_tipo_empleado)
SELECT '0801199000001', 'Administrador', 'VetCare', '9900-1122', 'admin@vetcare.hn', 1, id_tipo_empleado
FROM tipo_empleado WHERE nombre_tipo_empleado = 'Administrador' LIMIT 1;

INSERT IGNORE INTO empleado (num_identidad_empleado, nombre_empleado, apellido_empleado, telefono_empleado, correo_electronico_empleado, estado, id_tipo_empleado)
SELECT '0801198800002', 'Sofía', 'Mendoza', '9911-2233', 'smendoza@vetcare.hn', 1, id_tipo_empleado
FROM tipo_empleado WHERE nombre_tipo_empleado = 'Médico Veterinario' LIMIT 1;

INSERT IGNORE INTO veterinario (codigo_colegiado, estado, num_identidad_empleado, id_especialidad)
SELECT 4521, 1, '0801198800002', id_especialidad
FROM especialidad WHERE nombre_especialidad = 'Medicina General' LIMIT 1;

INSERT IGNORE INTO usuario (nombre_usuario, `contraseña_hash`, activo, num_identidad_empleado, id_rol)
SELECT 'admin', SHA2('admin123', 256), 1, '0801199000001', id_rol
FROM rol WHERE nombre = 'ADMIN' LIMIT 1;

-- 3. Clientes y Pacientes de demostración
INSERT IGNORE INTO cliente (num_identidad_cliente, nombre, cliente_apellidos, telefono, correo_electronico, direccion, activo) VALUES
('0801199501001', 'Carlos', 'Hernández', '9876-5432', 'carlos.h@mail.com', 'Col. Kennedy, Tegucigalpa', 1),
('0801199802002', 'María', 'López', '9765-4321', 'maria.l@mail.com', 'Res. Las Uvas, Tegucigalpa', 1),
('0801199203003', 'Jorge', 'Pineda', '9654-3210', 'jorge.p@mail.com', 'Col. Palmira, Tegucigalpa', 1);

INSERT IGNORE INTO paciente (codigo_paciente, nombre, apellido, fecha_nacimiento, peso_kg, nacimiento_estimado, descripcion, id_cliente, id_raza, id_sexo, id_color, id_estado_esterilizacion, id_estado_paciente, activo)
SELECT 'PAC0001', 'Max', 'Hernández', '2022-05-12', 24.50, 0, 'Muy activo y sociable', '0801199501001',
       (SELECT id_raza FROM raza WHERE nombre_raza = 'Labrador Retriever' LIMIT 1),
       (SELECT id_sexo FROM sexo WHERE nombre_sexo = 'Macho' LIMIT 1),
       (SELECT id_color FROM color WHERE nombre_color = 'Dorado' LIMIT 1),
       (SELECT id_estado_esterilizacion FROM estado_esterilizacion WHERE nombre_estado_esterilizacion = 'Esterilizado' LIMIT 1),
       (SELECT id_estado_paciente FROM estado_paciente WHERE nombre_estado_paciente = 'Saludable' LIMIT 1), 1;

INSERT IGNORE INTO paciente (codigo_paciente, nombre, apellido, fecha_nacimiento, peso_kg, nacimiento_estimado, descripcion, id_cliente, id_raza, id_sexo, id_color, id_estado_esterilizacion, id_estado_paciente, activo)
SELECT 'PAC0002', 'Luna', 'López', '2023-08-20', 4.20, 0, 'Gata tranquila, interior', '0801199802002',
       (SELECT id_raza FROM raza WHERE nombre_raza = 'Siamés' LIMIT 1),
       (SELECT id_sexo FROM sexo WHERE nombre_sexo = 'Hembra' LIMIT 1),
       (SELECT id_color FROM color WHERE nombre_color = 'Blanco' LIMIT 1),
       (SELECT id_estado_esterilizacion FROM estado_esterilizacion WHERE nombre_estado_esterilizacion = 'Esterilizado' LIMIT 1),
       (SELECT id_estado_paciente FROM estado_paciente WHERE nombre_estado_paciente = 'Saludable' LIMIT 1), 1;

INSERT IGNORE INTO paciente (codigo_paciente, nombre, apellido, fecha_nacimiento, peso_kg, nacimiento_estimado, descripcion, id_cliente, id_raza, id_sexo, id_color, id_estado_esterilizacion, id_estado_paciente, activo)
SELECT 'PAC0003', 'Rocky', 'Pineda', '2021-11-03', 31.00, 0, 'Control dermatológico', '0801199203003',
       (SELECT id_raza FROM raza WHERE nombre_raza = 'Pastor Alemán' LIMIT 1),
       (SELECT id_sexo FROM sexo WHERE nombre_sexo = 'Macho' LIMIT 1),
       (SELECT id_color FROM color WHERE nombre_color = 'Negro' LIMIT 1),
       (SELECT id_estado_esterilizacion FROM estado_esterilizacion WHERE nombre_estado_esterilizacion = 'No Esterilizado' LIMIT 1),
       (SELECT id_estado_paciente FROM estado_paciente WHERE nombre_estado_paciente = 'En Tratamiento' LIMIT 1), 1;

INSERT IGNORE INTO paciente (codigo_paciente, nombre, apellido, fecha_nacimiento, peso_kg, nacimiento_estimado, descripcion, id_cliente, id_raza, id_sexo, id_color, id_estado_esterilizacion, id_estado_paciente, activo)
SELECT 'PAC0004', 'Kiko', 'López', '2024-02-10', 0.12, 1, 'Ave doméstica', '0801199802002',
       (SELECT id_raza FROM raza WHERE nombre_raza = 'Periquito' LIMIT 1),
       (SELECT id_sexo FROM sexo WHERE nombre_sexo = 'Macho' LIMIT 1),
       (SELECT id_color FROM color WHERE nombre_color = 'Dorado' LIMIT 1),
       (SELECT id_estado_esterilizacion FROM estado_esterilizacion WHERE nombre_estado_esterilizacion = 'No Esterilizado' LIMIT 1),
       (SELECT id_estado_paciente FROM estado_paciente WHERE nombre_estado_paciente = 'Saludable' LIMIT 1), 1;

-- 4. Servicios y Productos + Stock
INSERT INTO servicio (nombre_servicio, descripcion, precio, estado)
SELECT 'Consulta General', 'Evaluación clínica completa', 450.00, 1
WHERE NOT EXISTS (SELECT 1 FROM servicio WHERE nombre_servicio = 'Consulta General');
INSERT INTO servicio (nombre_servicio, descripcion, precio, estado)
SELECT 'Vacunación Anual', 'Aplicación de vacuna + carnet', 600.00, 1
WHERE NOT EXISTS (SELECT 1 FROM servicio WHERE nombre_servicio = 'Vacunación Anual');
INSERT INTO servicio (nombre_servicio, descripcion, precio, estado)
SELECT 'Baño y Grooming', 'Baño medicado, corte de uñas y cepillado', 550.00, 1
WHERE NOT EXISTS (SELECT 1 FROM servicio WHERE nombre_servicio = 'Baño y Grooming');
INSERT INTO servicio (nombre_servicio, descripcion, precio, estado)
SELECT 'Desparasitación', 'Desparasitación interna y externa', 350.00, 1
WHERE NOT EXISTS (SELECT 1 FROM servicio WHERE nombre_servicio = 'Desparasitación');

INSERT INTO producto (nombre_producto, descripcion, tipo_medida, precio_venta, estado, proveedor_id_proveedor, categoria_producto_id_categoria_producto)
SELECT 'Alimento Premium Adulto 15kg', 'Nutrición balanceada para perros adultos', 'Bolsa 15kg', 1450.00, 1,
       (SELECT id_proveedor FROM proveedor LIMIT 1),
       (SELECT id_categoria_producto FROM categoria_producto WHERE nombre_categoria = 'Alimentos' LIMIT 1)
WHERE NOT EXISTS (SELECT 1 FROM producto WHERE nombre_producto = 'Alimento Premium Adulto 15kg');

INSERT INTO producto (nombre_producto, descripcion, tipo_medida, precio_venta, estado, proveedor_id_proveedor, categoria_producto_id_categoria_producto)
SELECT 'Shampoo Antipulgas 500ml', 'Fórmula suave hipoalergénica', 'Frasco', 320.00, 1,
       (SELECT id_proveedor FROM proveedor LIMIT 1),
       (SELECT id_categoria_producto FROM categoria_producto WHERE nombre_categoria = 'Higiene y Cuidado' LIMIT 1)
WHERE NOT EXISTS (SELECT 1 FROM producto WHERE nombre_producto = 'Shampoo Antipulgas 500ml');

INSERT INTO producto (nombre_producto, descripcion, tipo_medida, precio_venta, estado, proveedor_id_proveedor, categoria_producto_id_categoria_producto)
SELECT 'Pipeta Antiparasitaria', 'Protección mensual contra pulgas y garrapatas', 'Unidad', 280.00, 1,
       (SELECT id_proveedor FROM proveedor LIMIT 1),
       (SELECT id_categoria_producto FROM categoria_producto WHERE nombre_categoria = 'Farmacia' LIMIT 1)
WHERE NOT EXISTS (SELECT 1 FROM producto WHERE nombre_producto = 'Pipeta Antiparasitaria');

INSERT IGNORE INTO stock_almacen (cantidad_actual, fecha_actualizacion, stock_minimo, stock_maximo, producto_id_producto, activo)
SELECT 18, NOW(), 5.00, 50.00, id_producto, 1 FROM producto WHERE nombre_producto = 'Alimento Premium Adulto 15kg';
INSERT IGNORE INTO stock_almacen (cantidad_actual, fecha_actualizacion, stock_minimo, stock_maximo, producto_id_producto, activo)
SELECT 3, NOW(), 5.00, 40.00, id_producto, 1 FROM producto WHERE nombre_producto = 'Shampoo Antipulgas 500ml';
INSERT IGNORE INTO stock_almacen (cantidad_actual, fecha_actualizacion, stock_minimo, stock_maximo, producto_id_producto, activo)
SELECT 24, NOW(), 8.00, 60.00, id_producto, 1 FROM producto WHERE nombre_producto = 'Pipeta Antiparasitaria';

-- 5. Citas y Facturas de demostración (solo si las tablas están vacías para no duplicar)
INSERT INTO cita (fecha_cita, hora_cita, motivo, observaciones, codigo_paciente, id_veterinario, id_estado_cita, id_usuario, activo)
SELECT CURDATE(), '09:00:00', 'Vacunación anual', 'Traer carnet', 'PAC0001',
       (SELECT id_veterinario FROM veterinario LIMIT 1),
       (SELECT id_estado_cita FROM estado_cita WHERE nombre_estado = 'Confirmada' LIMIT 1),
       (SELECT id_usuario FROM usuario WHERE nombre_usuario = 'admin' LIMIT 1), 1
WHERE NOT EXISTS (SELECT 1 FROM cita);

INSERT INTO cita (fecha_cita, hora_cita, motivo, observaciones, codigo_paciente, id_veterinario, id_estado_cita, id_usuario, activo)
SELECT CURDATE(), '10:30:00', 'Revisión general', NULL, 'PAC0002',
       (SELECT id_veterinario FROM veterinario LIMIT 1),
       (SELECT id_estado_cita FROM estado_cita WHERE nombre_estado = 'Pendiente' LIMIT 1),
       (SELECT id_usuario FROM usuario WHERE nombre_usuario = 'admin' LIMIT 1), 1
WHERE (SELECT COUNT(*) FROM cita) = 1;

INSERT INTO cita (fecha_cita, hora_cita, motivo, observaciones, codigo_paciente, id_veterinario, id_estado_cita, id_usuario, activo)
SELECT DATE_SUB(CURDATE(), INTERVAL 15 DAY), '14:00:00', 'Control dermatológico', 'Mejoría notable', 'PAC0003',
       (SELECT id_veterinario FROM veterinario LIMIT 1),
       (SELECT id_estado_cita FROM estado_cita WHERE nombre_estado = 'Completada' LIMIT 1),
       (SELECT id_usuario FROM usuario WHERE nombre_usuario = 'admin' LIMIT 1), 1
WHERE (SELECT COUNT(*) FROM cita) = 2;

-- Facturas históricas de demostración (solo si factura está vacía, vinculadas a una caja demo cerrada)
DROP PROCEDURE IF EXISTS `sp_seed_facturas_demo`;
DELIMITER $$
CREATE PROCEDURE `sp_seed_facturas_demo`()
BEGIN
    DECLARE v_id_admin INT UNSIGNED DEFAULT NULL;
    DECLARE v_id_cierre_demo INT DEFAULT NULL;

    IF NOT EXISTS (SELECT 1 FROM factura) THEN
        SELECT id_usuario INTO v_id_admin
        FROM usuario
        WHERE activo = 1
        ORDER BY id_usuario ASC
        LIMIT 1;

        IF v_id_admin IS NOT NULL THEN
            CALL sp_cierre_caja_abrir(v_id_admin, 500.00, 'Jornada inicial de demostración histórica', v_id_cierre_demo);

            INSERT INTO factura (fecha_emision, subtotal, impuesto, descuento, total, id_cliente, id_consulta, id_estado_factura, id_metodo_pago, id_cierre, id_usuario, activo)
            SELECT DATE_SUB(NOW(), INTERVAL 2 MONTH), 1600.00, 240.00, 0.00, 1840.00, '0801199501001', NULL,
                   (SELECT id_estado_factura FROM estado_factura WHERE descripcion_estado = 'Pagada' LIMIT 1),
                   (SELECT id_metodo_pago FROM metodo_pago WHERE nombre_metodo = 'Efectivo' LIMIT 1),
                   v_id_cierre_demo, v_id_admin, 1;

            INSERT INTO factura (fecha_emision, subtotal, impuesto, descuento, total, id_cliente, id_consulta, id_estado_factura, id_metodo_pago, id_cierre, id_usuario, activo)
            SELECT DATE_SUB(NOW(), INTERVAL 1 MONTH), 2450.00, 367.50, 50.00, 2767.50, '0801199802002', NULL,
                   (SELECT id_estado_factura FROM estado_factura WHERE descripcion_estado = 'Pagada' LIMIT 1),
                   (SELECT id_metodo_pago FROM metodo_pago WHERE nombre_metodo = 'Tarjeta de Crédito/Débito' LIMIT 1),
                   v_id_cierre_demo, v_id_admin, 1;

            INSERT INTO factura (fecha_emision, subtotal, impuesto, descuento, total, id_cliente, id_consulta, id_estado_factura, id_metodo_pago, id_cierre, id_usuario, activo)
            SELECT NOW(), 3200.00, 480.00, 0.00, 3680.00, '0801199203003', NULL,
                   (SELECT id_estado_factura FROM estado_factura WHERE descripcion_estado = 'Pagada' LIMIT 1),
                   (SELECT id_metodo_pago FROM metodo_pago WHERE nombre_metodo = 'Transferencia Bancaria' LIMIT 1),
                   v_id_cierre_demo, v_id_admin, 1;

            INSERT INTO detalle_factura (cantidad, precio_unitario, descuento, impuesto, id_tipo_item, id_servicio, id_factura, producto_id_producto, activo)
            SELECT 2, 450.00, 0.00, 135.00,
                   (SELECT id_tipo_item FROM tipo_item WHERE item_descripcion = 'Servicio' LIMIT 1),
                   (SELECT id_servicio FROM servicio WHERE nombre_servicio = 'Consulta General' LIMIT 1),
                   (SELECT MIN(id_factura) FROM factura), NULL, 1;

            INSERT INTO detalle_factura (cantidad, precio_unitario, descuento, impuesto, id_tipo_item, id_servicio, id_factura, producto_id_producto, activo)
            SELECT 3, 600.00, 0.00, 270.00,
                   (SELECT id_tipo_item FROM tipo_item WHERE item_descripcion = 'Servicio' LIMIT 1),
                   (SELECT id_servicio FROM servicio WHERE nombre_servicio = 'Vacunación Anual' LIMIT 1),
                   (SELECT MAX(id_factura) FROM factura), NULL, 1;

            INSERT INTO detalle_factura (cantidad, precio_unitario, descuento, impuesto, id_tipo_item, id_servicio, id_factura, producto_id_producto, activo)
            SELECT 2, 550.00, 0.00, 165.00,
                   (SELECT id_tipo_item FROM tipo_item WHERE item_descripcion = 'Servicio' LIMIT 1),
                   (SELECT id_servicio FROM servicio WHERE nombre_servicio = 'Baño y Grooming' LIMIT 1),
                   (SELECT MAX(id_factura) FROM factura), NULL, 1;

            CALL sp_cierre_caja_cerrar(v_id_cierre_demo, 2340.00, 'Cierre inicial de demostración histórica');
        END IF;
    END IF;
END$$
DELIMITER ;
CALL `sp_seed_facturas_demo`();
DROP PROCEDURE IF EXISTS `sp_seed_facturas_demo`;

-- ============================================================================
-- SECCIÓN 5.2: CATÁLOGO AMPLIADO DE ESPECIES, RAZAS, PRODUCTOS Y USUARIOS DEMO
-- ============================================================================

INSERT IGNORE INTO especie (nombre_especie, activo) VALUES
('Canino', 1),
('Felino', 1),
('Ave', 1),
('Conejo', 1),
('Hámster', 1),
('Tortuga', 1),
('Reptil (Iguana)', 1),
('Pez Ornamental', 1);

-- Helper temporal idempotente para insertar razas/variedades sin duplicar
DROP PROCEDURE IF EXISTS `sp_seed_raza_si_no_existe`;
DELIMITER $$
CREATE PROCEDURE `sp_seed_raza_si_no_existe`(
    IN p_especie VARCHAR(50),
    IN p_raza VARCHAR(60)
)
BEGIN
    DECLARE v_id_especie INT DEFAULT NULL;

    SELECT id_especie INTO v_id_especie
    FROM especie
    WHERE LOWER(nombre_especie) = LOWER(p_especie)
    LIMIT 1;

    IF v_id_especie IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM raza
        WHERE id_especie = v_id_especie
          AND LOWER(nombre_raza) = LOWER(TRIM(p_raza))
    ) THEN
        INSERT INTO raza (nombre_raza, id_especie, activo)
        VALUES (TRIM(p_raza), v_id_especie, 1);
    END IF;
END$$
DELIMITER ;

-- ----------------------------------------------------------------------------
-- 2. Catálogo completo de Razas / Tipos / Variedades por Especie
-- ----------------------------------------------------------------------------

-- 2.1 Caninos (perros) - 41 opciones (40 solicitadas + Otra)
CALL sp_seed_raza_si_no_existe('Canino', 'Labrador Retriever');
CALL sp_seed_raza_si_no_existe('Canino', 'Golden Retriever');
CALL sp_seed_raza_si_no_existe('Canino', 'Pastor alemán');
CALL sp_seed_raza_si_no_existe('Canino', 'Pastor belga malinois');
CALL sp_seed_raza_si_no_existe('Canino', 'Chihuahua');
CALL sp_seed_raza_si_no_existe('Canino', 'Poodle');
CALL sp_seed_raza_si_no_existe('Canino', 'Bulldog francés');
CALL sp_seed_raza_si_no_existe('Canino', 'Bulldog inglés');
CALL sp_seed_raza_si_no_existe('Canino', 'Pitbull americano');
CALL sp_seed_raza_si_no_existe('Canino', 'American Bully');
CALL sp_seed_raza_si_no_existe('Canino', 'Rottweiler');
CALL sp_seed_raza_si_no_existe('Canino', 'Dóberman');
CALL sp_seed_raza_si_no_existe('Canino', 'Husky siberiano');
CALL sp_seed_raza_si_no_existe('Canino', 'Alaskan Malamute');
CALL sp_seed_raza_si_no_existe('Canino', 'Beagle');
CALL sp_seed_raza_si_no_existe('Canino', 'Dálmata');
CALL sp_seed_raza_si_no_existe('Canino', 'Schnauzer');
CALL sp_seed_raza_si_no_existe('Canino', 'Pomerania');
CALL sp_seed_raza_si_no_existe('Canino', 'Shih Tzu');
CALL sp_seed_raza_si_no_existe('Canino', 'Yorkshire Terrier');
CALL sp_seed_raza_si_no_existe('Canino', 'Dachshund (perro salchicha)');
CALL sp_seed_raza_si_no_existe('Canino', 'Border Collie');
CALL sp_seed_raza_si_no_existe('Canino', 'Bóxer');
CALL sp_seed_raza_si_no_existe('Canino', 'Gran danés');
CALL sp_seed_raza_si_no_existe('Canino', 'San Bernardo');
CALL sp_seed_raza_si_no_existe('Canino', 'Chow Chow');
CALL sp_seed_raza_si_no_existe('Canino', 'Akita Inu');
CALL sp_seed_raza_si_no_existe('Canino', 'Samoyedo');
CALL sp_seed_raza_si_no_existe('Canino', 'Cocker Spaniel');
CALL sp_seed_raza_si_no_existe('Canino', 'Jack Russell Terrier');
CALL sp_seed_raza_si_no_existe('Canino', 'Maltés');
CALL sp_seed_raza_si_no_existe('Canino', 'Pug');
CALL sp_seed_raza_si_no_existe('Canino', 'Bichón frisé');
CALL sp_seed_raza_si_no_existe('Canino', 'Cane Corso');
CALL sp_seed_raza_si_no_existe('Canino', 'Boston Terrier');
CALL sp_seed_raza_si_no_existe('Canino', 'Pastor australiano');
CALL sp_seed_raza_si_no_existe('Canino', 'Shar Pei');
CALL sp_seed_raza_si_no_existe('Canino', 'Mastín napolitano');
CALL sp_seed_raza_si_no_existe('Canino', 'Mestizo');
CALL sp_seed_raza_si_no_existe('Canino', 'Raza desconocida');
CALL sp_seed_raza_si_no_existe('Canino', 'Otra');

-- 2.2 Felinos (gatos) - 27 opciones (26 solicitadas + Otra)
CALL sp_seed_raza_si_no_existe('Felino', 'Siamés');
CALL sp_seed_raza_si_no_existe('Felino', 'Persa');
CALL sp_seed_raza_si_no_existe('Felino', 'Maine Coon');
CALL sp_seed_raza_si_no_existe('Felino', 'Bengalí');
CALL sp_seed_raza_si_no_existe('Felino', 'Ragdoll');
CALL sp_seed_raza_si_no_existe('Felino', 'Esfinge (Sphynx)');
CALL sp_seed_raza_si_no_existe('Felino', 'Angora turco');
CALL sp_seed_raza_si_no_existe('Felino', 'Azul ruso');
CALL sp_seed_raza_si_no_existe('Felino', 'British Shorthair');
CALL sp_seed_raza_si_no_existe('Felino', 'American Shorthair');
CALL sp_seed_raza_si_no_existe('Felino', 'Scottish Fold');
CALL sp_seed_raza_si_no_existe('Felino', 'Abisinio');
CALL sp_seed_raza_si_no_existe('Felino', 'Bosque de Noruega');
CALL sp_seed_raza_si_no_existe('Felino', 'Himalayo');
CALL sp_seed_raza_si_no_existe('Felino', 'Birmano');
CALL sp_seed_raza_si_no_existe('Felino', 'Bombay');
CALL sp_seed_raza_si_no_existe('Felino', 'Siberiano');
CALL sp_seed_raza_si_no_existe('Felino', 'Devon Rex');
CALL sp_seed_raza_si_no_existe('Felino', 'Cornish Rex');
CALL sp_seed_raza_si_no_existe('Felino', 'Manx');
CALL sp_seed_raza_si_no_existe('Felino', 'Munchkin');
CALL sp_seed_raza_si_no_existe('Felino', 'Oriental de pelo corto');
CALL sp_seed_raza_si_no_existe('Felino', 'Balinés');
CALL sp_seed_raza_si_no_existe('Felino', 'Savannah');
CALL sp_seed_raza_si_no_existe('Felino', 'Mestizo');
CALL sp_seed_raza_si_no_existe('Felino', 'Raza desconocida');
CALL sp_seed_raza_si_no_existe('Felino', 'Otra');

-- 2.3 Conejos - 18 opciones (17 solicitadas + Otra)
CALL sp_seed_raza_si_no_existe('Conejo', 'Holland Lop');
CALL sp_seed_raza_si_no_existe('Conejo', 'Mini Lop');
CALL sp_seed_raza_si_no_existe('Conejo', 'Cabeza de león');
CALL sp_seed_raza_si_no_existe('Conejo', 'Rex');
CALL sp_seed_raza_si_no_existe('Conejo', 'Mini Rex');
CALL sp_seed_raza_si_no_existe('Conejo', 'Angora inglés');
CALL sp_seed_raza_si_no_existe('Conejo', 'Angora francés');
CALL sp_seed_raza_si_no_existe('Conejo', 'Gigante de Flandes');
CALL sp_seed_raza_si_no_existe('Conejo', 'Enano holandés');
CALL sp_seed_raza_si_no_existe('Conejo', 'Californiano');
CALL sp_seed_raza_si_no_existe('Conejo', 'Nueva Zelanda');
CALL sp_seed_raza_si_no_existe('Conejo', 'Belier francés');
CALL sp_seed_raza_si_no_existe('Conejo', 'Holandés');
CALL sp_seed_raza_si_no_existe('Conejo', 'Himalayo');
CALL sp_seed_raza_si_no_existe('Conejo', 'Mariposa inglés');
CALL sp_seed_raza_si_no_existe('Conejo', 'Mestizo');
CALL sp_seed_raza_si_no_existe('Conejo', 'Raza desconocida');
CALL sp_seed_raza_si_no_existe('Conejo', 'Otra');

-- 2.4 Hámsteres (tipos / variedades)
CALL sp_seed_raza_si_no_existe('Hámster', 'Sirio');
CALL sp_seed_raza_si_no_existe('Hámster', 'Roborovski');
CALL sp_seed_raza_si_no_existe('Hámster', 'Enano ruso de Campbell');
CALL sp_seed_raza_si_no_existe('Hámster', 'Enano ruso de invierno');
CALL sp_seed_raza_si_no_existe('Hámster', 'Chino');
CALL sp_seed_raza_si_no_existe('Hámster', 'Otra');
CALL sp_seed_raza_si_no_existe('Hámster', 'No especificada');

-- 2.5 Aves (tipos / especies)
CALL sp_seed_raza_si_no_existe('Ave', 'Periquito australiano');
CALL sp_seed_raza_si_no_existe('Ave', 'Canario');
CALL sp_seed_raza_si_no_existe('Ave', 'Ninfa o cacatúa carolina');
CALL sp_seed_raza_si_no_existe('Ave', 'Agapornis');
CALL sp_seed_raza_si_no_existe('Ave', 'Loro gris africano');
CALL sp_seed_raza_si_no_existe('Ave', 'Loro amazónico');
CALL sp_seed_raza_si_no_existe('Ave', 'Guacamaya roja');
CALL sp_seed_raza_si_no_existe('Ave', 'Guacamaya azul y amarilla');
CALL sp_seed_raza_si_no_existe('Ave', 'Cacatúa blanca');
CALL sp_seed_raza_si_no_existe('Ave', 'Diamante mandarín');
CALL sp_seed_raza_si_no_existe('Ave', 'Diamante de Gould');
CALL sp_seed_raza_si_no_existe('Ave', 'Paloma doméstica');
CALL sp_seed_raza_si_no_existe('Ave', 'Gallina doméstica');
CALL sp_seed_raza_si_no_existe('Ave', 'Cotorra argentina');
CALL sp_seed_raza_si_no_existe('Ave', 'Codorniz japonesa');
CALL sp_seed_raza_si_no_existe('Ave', 'Otra');
CALL sp_seed_raza_si_no_existe('Ave', 'No especificada');

-- 2.6 Tortugas (tipos / especies)
CALL sp_seed_raza_si_no_existe('Tortuga', 'Tortuga de orejas rojas');
CALL sp_seed_raza_si_no_existe('Tortuga', 'Tortuga de orejas amarillas');
CALL sp_seed_raza_si_no_existe('Tortuga', 'Tortuga rusa');
CALL sp_seed_raza_si_no_existe('Tortuga', 'Tortuga mediterránea');
CALL sp_seed_raza_si_no_existe('Tortuga', 'Tortuga sulcata');
CALL sp_seed_raza_si_no_existe('Tortuga', 'Tortuga de patas rojas');
CALL sp_seed_raza_si_no_existe('Tortuga', 'Tortuga de patas amarillas');
CALL sp_seed_raza_si_no_existe('Tortuga', 'Tortuga almizclera');
CALL sp_seed_raza_si_no_existe('Tortuga', 'Tortuga de caja');
CALL sp_seed_raza_si_no_existe('Tortuga', 'Otra');
CALL sp_seed_raza_si_no_existe('Tortuga', 'No especificada');
CALL sp_seed_raza_si_no_existe('Tortuga', 'No aplica');

-- 2.7 Reptiles / Iguanas (tipos / especies)
CALL sp_seed_raza_si_no_existe('Reptil (Iguana)', 'Iguana verde');
CALL sp_seed_raza_si_no_existe('Reptil (Iguana)', 'Iguana azul');
CALL sp_seed_raza_si_no_existe('Reptil (Iguana)', 'Gecko leopardo');
CALL sp_seed_raza_si_no_existe('Reptil (Iguana)', 'Gecko crestado');
CALL sp_seed_raza_si_no_existe('Reptil (Iguana)', 'Dragón barbudo');
CALL sp_seed_raza_si_no_existe('Reptil (Iguana)', 'Camaleón velado');
CALL sp_seed_raza_si_no_existe('Reptil (Iguana)', 'Camaleón pantera');
CALL sp_seed_raza_si_no_existe('Reptil (Iguana)', 'Escinco de lengua azul');
CALL sp_seed_raza_si_no_existe('Reptil (Iguana)', 'Otra');
CALL sp_seed_raza_si_no_existe('Reptil (Iguana)', 'No especificada');
CALL sp_seed_raza_si_no_existe('Reptil (Iguana)', 'No aplica');

-- 2.8 Peces ornamentales (tipos / variedades)
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Betta');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Goldfish');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Guppy');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Molly');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Platy');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Pez espada');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Pez ángel');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Tetra neón');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Pez disco');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Carpa koi');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Pez cebra');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Gourami');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Corydora');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Óscar');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Pleco');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'Otra');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'No especificada');
CALL sp_seed_raza_si_no_existe('Pez Ornamental', 'No aplica');

DROP PROCEDURE IF EXISTS `sp_seed_raza_si_no_existe`;

-- ----------------------------------------------------------------------------
-- 3. Categorías de Productos y 25 Productos de Demostración con Imágenes PNG
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_seed_categoria_si_no_existe`;
DROP PROCEDURE IF EXISTS `sp_seed_producto_demo`;

DELIMITER $$
CREATE PROCEDURE `sp_seed_categoria_si_no_existe`(
    IN p_nombre VARCHAR(60),
    IN p_desc VARCHAR(200)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM categoria_producto WHERE LOWER(nombre_categoria) = LOWER(TRIM(p_nombre))) THEN
        INSERT INTO categoria_producto (nombre_categoria, descripcion, estado)
        VALUES (TRIM(p_nombre), TRIM(p_desc), 1);
    END IF;
END$$

CREATE PROCEDURE `sp_seed_producto_demo`(
    IN p_nombre VARCHAR(100),
    IN p_desc VARCHAR(255),
    IN p_medida VARCHAR(20),
    IN p_precio DECIMAL(10,2),
    IN p_categoria VARCHAR(60),
    IN p_ruta_img VARCHAR(255),
    IN p_stock INT,
    IN p_min DECIMAL(10,2),
    IN p_max DECIMAL(10,2)
)
BEGIN
    DECLARE v_id_cat INT DEFAULT NULL;
    DECLARE v_id_prov INT DEFAULT NULL;
    DECLARE v_id_prod INT DEFAULT NULL;

    SELECT id_categoria_producto INTO v_id_cat
    FROM categoria_producto
    WHERE LOWER(nombre_categoria) = LOWER(TRIM(p_categoria))
    LIMIT 1;

    SELECT id_proveedor INTO v_id_prov
    FROM proveedor
    WHERE activo = 1
    ORDER BY id_proveedor ASC
    LIMIT 1;

    IF v_id_cat IS NOT NULL AND v_id_prov IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM producto WHERE LOWER(nombre_producto) = LOWER(TRIM(p_nombre))) THEN
        INSERT INTO producto (
            nombre_producto, descripcion, tipo_medida, precio_venta, ruta_imagen, estado,
            proveedor_id_proveedor, categoria_producto_id_categoria_producto
        ) VALUES (
            TRIM(p_nombre), TRIM(p_desc), TRIM(p_medida), p_precio, p_ruta_img, 1,
            v_id_prov, v_id_cat
        );
        SET v_id_prod = LAST_INSERT_ID();

        INSERT INTO stock_almacen (cantidad_actual, fecha_actualizacion, stock_minimo, stock_maximo, producto_id_producto, activo)
        VALUES (p_stock, NOW(), p_min, p_max, v_id_prod, 1);
    END IF;
END$$
DELIMITER ;

CALL sp_seed_categoria_si_no_existe('Alimentos para perros', 'Concentrados secos, húmedos y snacks para caninos');
CALL sp_seed_categoria_si_no_existe('Alimentos para gatos', 'Nutrición balanceada y premios para felinos');
CALL sp_seed_categoria_si_no_existe('Alimentos para aves y conejos', 'Mezclas de semillas, heno y pellets');
CALL sp_seed_categoria_si_no_existe('Accesorios para mascotas', 'Transportadoras, placas y accesorios de paseo');
CALL sp_seed_categoria_si_no_existe('Productos de higiene', 'Shampoos, cepillos, arena sanitaria y limpieza');
CALL sp_seed_categoria_si_no_existe('Juguetes', 'Juguetes interactivos, mordedores y rascadores');
CALL sp_seed_categoria_si_no_existe('Collares y correas', 'Collares ajustables, arneses y correas retráctiles');
CALL sp_seed_categoria_si_no_existe('Camas para mascotas', 'Camas ortopédicas, cuevas y colchonetas');
CALL sp_seed_categoria_si_no_existe('Comederos y bebederos', 'Platos de acero, dispensadores y fuentes de agua');
CALL sp_seed_categoria_si_no_existe('Productos de cuidado animal', 'Vitaminas, bálsamos, antipulgas y primeros auxilios');

-- 25 Productos nuevos (Datos de demostración con rutas relativas a imagenes_productos/)
CALL sp_seed_producto_demo('Croquetas Cachorro Pollo 8kg', '[Demo] Alimento completo rico en DHA para cachorros', 'Bolsa 8kg', 980.00, 'Alimentos para perros', 'imagenes_productos/prod_20261208_102648_9b397882.png', 22, 5.00, 60.00);
CALL sp_seed_producto_demo('Concentrado Perro Senior 10kg', '[Demo] Fórmula baja en grasa con glucosamina articular', 'Bolsa 10kg', 1290.00, 'Alimentos para perros', 'imagenes_productos/prod_20261208_134229_444421f8.jpg', 14, 4.00, 45.00);
CALL sp_seed_producto_demo('Snacks Dentales Caninos x12', '[Demo] Barras masticables para higiene bucal diaria', 'Paquete', 240.00, 'Alimentos para perros', 'imagenes_productos/prod_20261208_105724_77c7ad1f.jpg', 35, 8.00, 80.00);

CALL sp_seed_producto_demo('Alimento Gato Salmón 5kg', '[Demo] Croquetas ricas en Omega 3 para pelaje brillante', 'Bolsa 5kg', 860.00, 'Alimentos para gatos', 'imagenes_productos/prod_20261208_133118_dfbc3e73.png', 19, 5.00, 50.00);
CALL sp_seed_producto_demo('Concentrado Gato Esterilizado 3kg', '[Demo] Control urinario y peso saludable para felinos', 'Bolsa 3kg', 620.00, 'Alimentos para gatos', 'imagenes_productos/prod_20261208_133516_fc40f305.jpg', 16, 5.00, 45.00);
CALL sp_seed_producto_demo('Paté Húmedo Atún Felino 150g', '[Demo] Alimento húmedo gourmet de atún natural', 'Lata', 65.00, 'Alimentos para gatos', 'imagenes_productos/prod_20261208_134325_7bb52513.jpg', 48, 12.00, 120.00);

CALL sp_seed_producto_demo('Mezcla Semillas Periquitos 1kg', '[Demo] Alpiste, mijo y vitaminas para aves ornamentales', 'Bolsa 1kg', 165.00, 'Alimentos para aves y conejos', 'imagenes_productos/prod_20261208_134339_6da7d5e6.png', 28, 6.00, 70.00);
CALL sp_seed_producto_demo('Pellets Fibra Conejos 2kg', '[Demo] Alimento balanceado con heno Timothy para conejos', 'Bolsa 2kg', 310.00, 'Alimentos para aves y conejos', 'imagenes_productos/prod_20261208_134436_6d8a2f94.jpg', 15, 4.00, 40.00);

CALL sp_seed_producto_demo('Transportadora Rígida Mediana', '[Demo] Jaula de viaje ventilada con seguro metálico', 'Unidad', 1350.00, 'Accesorios para mascotas', 'imagenes_productos/prod_20261208_134548_fbd98189.jpg', 7, 3.00, 20.00);
CALL sp_seed_producto_demo('Placa Identificadora Grabable', '[Demo] Placa metálica inoxidable en forma de huella', 'Unidad', 120.00, 'Accesorios para mascotas', 'imagenes_productos/prod_20261208_134744_6ac41057.jpg', 40, 10.00, 100.00);

CALL sp_seed_producto_demo('Arena Sanitaria Aglomerante 10kg', '[Demo] Control de olores con carbón activado para gatos', 'Bolsa 10kg', 390.00, 'Productos de higiene', 'imagenes_productos/prod_20261208_135017_a0290fb2.jpg', 25, 6.00, 60.00);
CALL sp_seed_producto_demo('Cepillo Carda Deslanador', '[Demo] Elimina pelo muerto con botón de autolimpieza', 'Unidad', 295.00, 'Productos de higiene', 'imagenes_productos/prod_20261208_135232_2abf8a9a.jpg', 18, 5.00, 50.00);
CALL sp_seed_producto_demo('Toallitas Húmedas Hipoalergénicas', '[Demo] Paquete x80 con aloe vera para patas y pelaje', 'Paquete', 175.00, 'Productos de higiene', 'imagenes_productos/prod_20261208_135400_07578f1c.jpg', 30, 8.00, 75.00);

CALL sp_seed_producto_demo('Hueso Mordedor Caucho Resistente', '[Demo] Juguete dental ultra resistente para perros', 'Unidad', 225.00, 'Juguetes', 'imagenes_productos/prod_20261208_135444_52f4a84a.jpg', 24, 6.00, 60.00);
CALL sp_seed_producto_demo('Pelota Interactiva Dispensadora', '[Demo] Estimula el juego y libera premios gradualmente', 'Unidad', 260.00, 'Juguetes', 'imagenes_productos/prod_20261208_135543_7de5bd3e.jpg', 20, 5.00, 50.00);
CALL sp_seed_producto_demo('Torre Rascador para Gatos', '[Demo] Poste de sisal natural con plataforma de felpa', 'Unidad', 1180.00, 'Juguetes', 'imagenes_productos/prod_20261208_135638_c8cbfdc7.jpg', 6, 2.00, 18.00);

CALL sp_seed_producto_demo('Collar Ajustable Reflectivo', '[Demo] Nylon acolchado con banda reflectiva nocturna', 'Unidad', 195.00, 'Collares y correas', 'imagenes_productos/prod_20261208_135716_999707ea.jpg', 26, 6.00, 65.00);
CALL sp_seed_producto_demo('Correa Retráctil 5 Metros', '[Demo] Mango ergonómico con freno de seguridad rápido', 'Unidad', 420.00, 'Collares y correas', 'imagenes_productos/prod_20261208_135817_73ae564c.jpg', 13, 4.00, 35.00);
CALL sp_seed_producto_demo('Arnés Antitirones Transpirable', '[Demo] Malla acolchada ergonómica talla mediana', 'Unidad', 485.00, 'Collares y correas', 'imagenes_productos/prod_20261208_135935_4b3b624e.jpg', 15, 4.00, 40.00);

CALL sp_seed_producto_demo('Cama Ortopédica Viscoelástica', '[Demo] Espuma de memoria con funda desmontable lavable', 'Unidad', 1490.00, 'Camas para mascotas', 'imagenes_productos/prod_20261208_140308_eb8af400.jpg', 8, 3.00, 20.00);
CALL sp_seed_producto_demo('Cama Cueva Felpa para Gatos', '[Demo] Refugio térmico acogedor con cojín reversible', 'Unidad', 890.00, 'Camas para mascotas', 'imagenes_productos/prod_20261208_140356_a2d7a5cc.jpg', 9, 3.00, 25.00);

CALL sp_seed_producto_demo('Comedero Doble Acero Inoxidable', '[Demo] Base antideslizante con dos tazones desmontables', 'Unidad', 340.00, 'Comederos y bebederos', 'imagenes_productos/prod_20261208_140449_08299ada.jpg', 21, 5.00, 50.00);
CALL sp_seed_producto_demo('Fuente Bebedero Automática 2L', '[Demo] Filtro de carbón y bomba silenciosa de circulación', 'Unidad', 950.00, 'Comederos y bebederos', 'imagenes_productos/prod_20261208_140629_8c7e183f.jpg', 10, 3.00, 25.00);

CALL sp_seed_producto_demo('Multivitamínico Omega 3-6-9', '[Demo] Suplemento líquido para piel, pelaje e inmunidad', 'Frasco 120ml', 410.00, 'Productos de cuidado animal', 'imagenes_productos/prod_20261208_140706_7f83f35f.jpg', 17, 5.00, 45.00);
CALL sp_seed_producto_demo('Bálsamo Protector de Almohadillas', '[Demo] Crema natural con manteca de karité y caléndula', 'Envase 60g', 265.00, 'Productos de cuidado animal', 'imagenes_productos/prod_20261208_140752_1f419696.jpg', 19, 5.00, 45.00);

DROP PROCEDURE IF EXISTS `sp_seed_categoria_si_no_existe`;
DROP PROCEDURE IF EXISTS `sp_seed_producto_demo`;

-- ----------------------------------------------------------------------------
-- 4. Usuarios de demostración para probar roles VETERINARIO y RECEPCION
--    (Solo se insertan si no existen; contraseñas en SHA-256)
-- ----------------------------------------------------------------------------
INSERT IGNORE INTO empleado (num_identidad_empleado, nombre_empleado, apellido_empleado, telefono_empleado, correo_electronico_empleado, estado, id_tipo_empleado)
SELECT '0801199300003', 'Laura', 'Castro', '9922-3344', 'lcastro@vetcare.hn', 1, id_tipo_empleado
FROM tipo_empleado WHERE LOWER(nombre_tipo_empleado) LIKE '%recep%' LIMIT 1;

INSERT IGNORE INTO usuario (nombre_usuario, `contraseña_hash`, activo, num_identidad_empleado, id_rol)
SELECT 'vet', SHA2('vet123', 256), 1, '0801198800002', id_rol
FROM rol WHERE UPPER(nombre) = 'VETERINARIO' LIMIT 1;

INSERT IGNORE INTO usuario (nombre_usuario, `contraseña_hash`, activo, num_identidad_empleado, id_rol)
SELECT 'recepcion', SHA2('recep123', 256), 1, '0801199300003', id_rol
FROM rol WHERE UPPER(nombre) LIKE 'RECEP%' LIMIT 1;

-- ============================================================================
-- SECCIÓN 5.3: 10 MEDICAMENTOS, 10 VACUNAS MÁS USADAS Y RUTAS DE IMÁGENES
-- ============================================================================

DROP PROCEDURE IF EXISTS `sp_seed_medicamento_si_no_existe`;
DROP PROCEDURE IF EXISTS `sp_seed_vacuna_si_no_existe`;

DELIMITER $$

CREATE PROCEDURE `sp_seed_medicamento_si_no_existe`(
    IN p_nombre VARCHAR(100),
    IN p_presentacion VARCHAR(80),
    IN p_descripcion VARCHAR(200),
    IN p_fab DATE,
    IN p_ven DATE
)
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM medicamento WHERE LOWER(TRIM(nombre_medicamento)) = LOWER(TRIM(p_nombre))
    ) THEN
        INSERT INTO medicamento (
            nombre_medicamento, presentacion, descripcion,
            fecha_fabricacion, fecha_vencimiento, ruta_imagen, activo
        ) VALUES (
            TRIM(p_nombre), TRIM(p_presentacion), TRIM(p_descripcion),
            p_fab, p_ven, NULL, 1
        );
    END IF;
END$$

CREATE PROCEDURE `sp_seed_vacuna_si_no_existe`(
    IN p_nombre VARCHAR(100),
    IN p_descripcion VARCHAR(200)
)
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM vacuna WHERE LOWER(TRIM(nombre_vacuna)) = LOWER(TRIM(p_nombre))
    ) THEN
        INSERT INTO vacuna (nombre_vacuna, descripcion, activo)
        VALUES (TRIM(p_nombre), TRIM(p_descripcion), 1);
    END IF;
END$$

DELIMITER ;

CALL sp_seed_medicamento_si_no_existe(
    'Amoxicilina + Ácido Clavulánico 250mg',
    'Tabletas x 10',
    'Antibiótico de amplio espectro para infecciones respiratorias, urinarias y cutáneas',
    '2026-03-01', '2028-03-01'
);
CALL sp_seed_medicamento_si_no_existe(
    'Enrofloxacina 50mg',
    'Comprimidos x 10',
    'Fluoroquinolona antibacteriana de uso veterinario para infecciones bacterianas severas',
    '2026-02-15', '2028-02-15'
);
CALL sp_seed_medicamento_si_no_existe(
    'Doxiciclina 100mg',
    'Tabletas x 14',
    'Antibiótico tetraciclínico de elección contra ehrlichiosis y enfermedades por garrapatas',
    '2026-03-10', '2028-03-10'
);
CALL sp_seed_medicamento_si_no_existe(
    'Metronidazol 250mg',
    'Comprimidos x 20',
    'Antiprotozoario y antibacteriano anaerobio para infecciones gastrointestinales y giardiasis',
    '2026-04-01', '2028-04-01'
);
CALL sp_seed_medicamento_si_no_existe(
    'Carprofeno 75mg',
    'Tabletas masticables x 14',
    'Antiinflamatorio no esteroideo (AINE) analgésico para osteoartritis y dolor posoperatorio',
    '2026-03-20', '2028-03-20'
);
CALL sp_seed_medicamento_si_no_existe(
    'Prednisolona 5mg',
    'Tabletas x 20',
    'Corticosteroide antiinflamatorio e inmunosupresor para alergias y dermatitis',
    '2026-04-15', '2028-04-15'
);
CALL sp_seed_medicamento_si_no_existe(
    'Omeprazol Veterinario 20mg',
    'Cápsulas x 14',
    'Inhibidor de la bomba de protones para gastritis, úlceras y protección gástrica',
    '2026-05-01', '2028-05-01'
);
CALL sp_seed_medicamento_si_no_existe(
    'Maropitant (Cerenia) 16mg',
    'Tabletas x 4',
    'Antiemético veterinario para prevención y control del vómito agudo y mareo por viaje',
    '2026-05-10', '2028-05-10'
);
CALL sp_seed_medicamento_si_no_existe(
    'Ivermectina 1% Inyectable',
    'Frasco 50ml',
    'Antiparasitario de amplio espectro contra parásitos internos, sarna y ácaros',
    '2026-06-01', '2028-06-01'
);
CALL sp_seed_medicamento_si_no_existe(
    'Praziquantel + Pirantel + Febantel',
    'Tabletas x 4',
    'Desparasitante interno de amplio espectro contra nematodos y cestodos (tenias)',
    '2026-06-15', '2028-06-15'
);

-- ----------------------------------------------------------------------------
-- 2. 10 Vacunas más usadas en clínicas veterinarias (sin duplicados)
-- ----------------------------------------------------------------------------
CALL sp_seed_vacuna_si_no_existe(
    'Séxtuple Canina (DHPPL+C)',
    'Protección canina contra moquillo, hepatitis, parvovirus, parainfluenza, leptospirosis y coronavirus'
);
CALL sp_seed_vacuna_si_no_existe(
    'Óctuple Canina',
    'Inmunización canina ampliada contra moquillo, parvovirus, adenovirus, parainfluenza y serovares de leptospira'
);
CALL sp_seed_vacuna_si_no_existe(
    'Puppy DP (Parvovirus + Moquillo)',
    'Vacuna inicial para cachorros desde las 6 semanas contra parvovirus y distemper canino'
);
CALL sp_seed_vacuna_si_no_existe(
    'Bordetella (Tos de las Perreras)',
    'Prevención contra traqueobronquitis infecciosa canina causada por Bordetella bronchiseptica'
);
CALL sp_seed_vacuna_si_no_existe(
    'Leptospirosis Tetravalente',
    'Protección específica contra cuatro serovares principales de Leptospira en perros'
);
CALL sp_seed_vacuna_si_no_existe(
    'Triple Felina (FVRCP)',
    'Vacuna esencial para gatos contra rinotraqueítis viral, calicivirus y panleucopenia felina'
);
CALL sp_seed_vacuna_si_no_existe(
    'Cuádruple Felina',
    'Inmunización felina contra rinotraqueítis, calicivirus, panleucopenia y Chlamydophila felis'
);
CALL sp_seed_vacuna_si_no_existe(
    'Leucemia Felina (FeLV)',
    'Protección contra el virus de la leucemia felina, recomendada para gatos con acceso al exterior'
);
CALL sp_seed_vacuna_si_no_existe(
    'Giardia Canina',
    'Vacuna auxiliar para reducir la incidencia y severidad de la infección intestinal por Giardia lamblia'
);
CALL sp_seed_vacuna_si_no_existe(
    'Mixomatosis y Enfermedad Hemorrágica (Conejos)',
    'Vacuna preventiva para conejos domésticos contra mixomatosis y enfermedad hemorrágica viral'
);

DROP PROCEDURE IF EXISTS `sp_seed_medicamento_si_no_existe`;
DROP PROCEDURE IF EXISTS `sp_seed_vacuna_si_no_existe`;

-- ----------------------------------------------------------------------------
-- 3. Sincronización de rutas relativas actualizadas de imágenes de productos
-- ----------------------------------------------------------------------------
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261205_211224_379bcc21.png' WHERE nombre_producto = 'Alimento Premium Adulto 15kg';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_101555_53cf630a.png' WHERE nombre_producto = 'Shampoo Antipulgas 500ml';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_101648_a844cc46.png' WHERE nombre_producto = 'Pipeta Antiparasitaria';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_102648_9b397882.png' WHERE nombre_producto = 'Croquetas Cachorro Pollo 8kg';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_134229_444421f8.jpg' WHERE nombre_producto = 'Concentrado Perro Senior 10kg';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_105724_77c7ad1f.jpg' WHERE nombre_producto = 'Snacks Dentales Caninos x12';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_133118_dfbc3e73.png' WHERE nombre_producto = 'Alimento Gato Salmón 5kg';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_133516_fc40f305.jpg' WHERE nombre_producto = 'Concentrado Gato Esterilizado 3kg';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_134325_7bb52513.jpg' WHERE nombre_producto = 'Paté Húmedo Atún Felino 150g';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_134339_6da7d5e6.png' WHERE nombre_producto = 'Mezcla Semillas Periquitos 1kg';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_134436_6d8a2f94.jpg' WHERE nombre_producto = 'Pellets Fibra Conejos 2kg';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_134548_fbd98189.jpg' WHERE nombre_producto = 'Transportadora Rígida Mediana';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_134744_6ac41057.jpg' WHERE nombre_producto = 'Placa Identificadora Grabable';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_135017_a0290fb2.jpg' WHERE nombre_producto = 'Arena Sanitaria Aglomerante 10kg';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_135232_2abf8a9a.jpg' WHERE nombre_producto = 'Cepillo Carda Deslanador';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_135400_07578f1c.jpg' WHERE nombre_producto = 'Toallitas Húmedas Hipoalergénicas';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_135444_52f4a84a.jpg' WHERE nombre_producto = 'Hueso Mordedor Caucho Resistente';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_135543_7de5bd3e.jpg' WHERE nombre_producto = 'Pelota Interactiva Dispensadora';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_135638_c8cbfdc7.jpg' WHERE nombre_producto = 'Torre Rascador para Gatos';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_135716_999707ea.jpg' WHERE nombre_producto = 'Collar Ajustable Reflectivo';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_135817_73ae564c.jpg' WHERE nombre_producto = 'Correa Retráctil 5 Metros';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_135935_4b3b624e.jpg' WHERE nombre_producto = 'Arnés Antitirones Transpirable';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_140308_eb8af400.jpg' WHERE nombre_producto = 'Cama Ortopédica Viscoelástica';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_140356_a2d7a5cc.jpg' WHERE nombre_producto = 'Cama Cueva Felpa para Gatos';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_140449_08299ada.jpg' WHERE nombre_producto = 'Comedero Doble Acero Inoxidable';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_140629_8c7e183f.jpg' WHERE nombre_producto = 'Fuente Bebedero Automática 2L';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_140706_7f83f35f.jpg' WHERE nombre_producto = 'Multivitamínico Omega 3-6-9';
UPDATE producto SET ruta_imagen = 'imagenes_productos/prod_20261208_140752_1f419696.jpg' WHERE nombre_producto = 'Bálsamo Protector de Almohadillas';
