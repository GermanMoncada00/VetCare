-- ============================================================================
-- VetCare - 02: Datos Semilla (Seed Data)
-- Archivo: 02_vetcare_datos_semilla.sql
-- Motor: MySQL 8.0+ | Esquema: vetcare | Codificación: UTF-8 (utf8mb4)
-- Requisito previo: haber ejecutado `01_vetcare_database.sql`.
-- ============================================================================
-- Este script es 100% idempotente: puede ejecutarse nuevamente sin duplicar
-- registros ni eliminar información existente.
--
-- Organización interna:
--   SECCIÓN A: Datos iniciales indispensables para el funcionamiento del sistema
--              (roles, tipos de empleado, especialidades, especies, 153 razas y
--              variedades, catálogos operativos/clínicos, categorías, servicios
--              base, 12 medicamentos, 12 vacunas y cuenta administrativa inicial).
--   SECCIÓN B: Datos ficticios destinados a pruebas y demostraciones
--              (personal/usuarios demo `vet` y `recepcion`, proveedores,
--              clientes, pacientes, 28 productos con existencias e imágenes
--              relativas, citas y facturas demo respetando apertura/cierre de caja).
-- ============================================================================

USE `vetcare`;

-- ============================================================================
-- SECCIÓN A: DATOS INICIALES INDISPENSABLES PARA EL FUNCIONAMIENTO DEL SISTEMA
-- ============================================================================

-- A.1 Roles del sistema (RBAC)
INSERT IGNORE INTO rol (nombre, descripcion_rol, activo) VALUES
('ADMIN', 'Administrador general del sistema VetCare', 1),
('VETERINARIO', 'Médico veterinario con acceso clínico', 1),
('RECEPCION', 'Recepción, agenda de citas y facturación', 1);

-- A.2 Tipos de empleado y especialidades médicas
INSERT IGNORE INTO tipo_empleado (nombre_tipo_empleado, activo) VALUES
('Administrador', 1),
('Médico Veterinario', 1),
('Recepcionista', 1),
('Asistente Clínico', 1);

INSERT IGNORE INTO especialidad (nombre_especialidad, descripcion_especialidad, activo) VALUES
('Medicina General', 'Atención preventiva, vacunas y consultas generales', 1),
('Cirugía Veterinaria', 'Procedimientos quirúrgicos menores y mayores', 1),
('Dermatología', 'Diagnóstico y tratamiento de afecciones de piel', 1);

-- A.3 Catálogo completo de especies animales (8 especies)
INSERT IGNORE INTO especie (nombre_especie, activo) VALUES
('Canino', 1),
('Felino', 1),
('Ave', 1),
('Conejo', 1),
('Hámster', 1),
('Tortuga', 1),
('Reptil (Iguana)', 1),
('Pez Ornamental', 1);

-- A.4 Catálogo base y ampliado de razas, tipos y variedades por especie (153 registros)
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

-- A.5 Catálogos clínicos, de agenda y de facturación
INSERT IGNORE INTO sexo (nombre_sexo, activo) VALUES
('Macho', 1),
('Hembra', 1);

INSERT IGNORE INTO color (nombre_color, activo) VALUES
('Dorado', 1),
('Negro', 1),
('Blanco', 1),
('Café', 1),
('Atigrado', 1);

INSERT IGNORE INTO estado_esterilizacion (nombre_estado_esterilizacion, activo) VALUES
('Esterilizado', 1),
('No Esterilizado', 1);

INSERT IGNORE INTO estado_paciente (nombre_estado_paciente, activo) VALUES
('Saludable', 1),
('En Tratamiento', 1),
('En Observación', 1);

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

-- A.6 Categorías de productos (13 categorías)
DROP PROCEDURE IF EXISTS `sp_seed_categoria_si_no_existe`;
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
DELIMITER ;

CALL sp_seed_categoria_si_no_existe('Alimentos', 'Concentrados y dietas medicadas');
CALL sp_seed_categoria_si_no_existe('Higiene y Cuidado', 'Shampoos, cepillos y antipulgas');
CALL sp_seed_categoria_si_no_existe('Farmacia', 'Suplementos y productos veterinarios');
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

DROP PROCEDURE IF EXISTS `sp_seed_categoria_si_no_existe`;

-- A.7 Servicios veterinarios base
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

-- A.8 Catálogo farmacológico base y ampliado (12 medicamentos más usados; rutas relativas en imagenes_medicamentos/)
INSERT IGNORE INTO medicamento (nombre_medicamento, presentacion, descripcion, fecha_fabricacion, fecha_vencimiento, ruta_imagen, activo) VALUES
('Amoxicilina Vet 250mg', 'Tabletas x 10', 'Antibiótico de amplio espectro', '2026-01-15', '2028-01-15', NULL, 1),
('Meloxicam 1.5mg/ml', 'Suspensión Oral 30ml', 'Antiinflamatorio no esteroideo', '2026-02-10', '2028-02-10', NULL, 1);

-- A.9 Catálogo de vacunas base y ampliado (12 vacunas más usadas)
INSERT INTO vacuna (nombre_vacuna, descripcion, activo)
SELECT 'Antirrábica', 'Vacuna anual contra la rabia', 1
WHERE NOT EXISTS (SELECT 1 FROM vacuna WHERE nombre_vacuna = 'Antirrábica');
INSERT INTO vacuna (nombre_vacuna, descripcion, activo)
SELECT 'Quíntuple Canina', 'Protección contra parvovirus, moquillo y más', 1
WHERE NOT EXISTS (SELECT 1 FROM vacuna WHERE nombre_vacuna = 'Quíntuple Canina');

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

-- A.10 Cuenta administrativa inicial indispensable (Usuario: admin | Contraseña: admin123)
INSERT IGNORE INTO empleado (num_identidad_empleado, nombre_empleado, apellido_empleado, telefono_empleado, correo_electronico_empleado, estado, id_tipo_empleado)
SELECT '0801199000001', 'Administrador', 'VetCare', '9900-1122', 'admin@vetcare.hn', 1, id_tipo_empleado
FROM tipo_empleado WHERE nombre_tipo_empleado = 'Administrador' LIMIT 1;

INSERT IGNORE INTO usuario (nombre_usuario, `contraseña_hash`, activo, num_identidad_empleado, id_rol)
SELECT 'admin', SHA2('admin123', 256), 1, '0801199000001', id_rol
FROM rol WHERE nombre = 'ADMIN' LIMIT 1;


-- ============================================================================
-- SECCIÓN B: DATOS FICTICIOS DESTINADOS A PRUEBAS Y DEMOSTRACIONES
-- ============================================================================

-- B.1 Personal, Veterinario y Usuarios de demostración
--     Veterinario:   vet / vet123
--     Recepcionista: recepcion / recep123
INSERT IGNORE INTO empleado (num_identidad_empleado, nombre_empleado, apellido_empleado, telefono_empleado, correo_electronico_empleado, estado, id_tipo_empleado)
SELECT '0801198800002', 'Sofía', 'Mendoza', '9911-2233', 'smendoza@vetcare.hn', 1, id_tipo_empleado
FROM tipo_empleado WHERE nombre_tipo_empleado = 'Médico Veterinario' LIMIT 1;

INSERT IGNORE INTO veterinario (codigo_colegiado, estado, num_identidad_empleado, id_especialidad)
SELECT 4521, 1, '0801198800002', id_especialidad
FROM especialidad WHERE nombre_especialidad = 'Medicina General' LIMIT 1;

INSERT IGNORE INTO empleado (num_identidad_empleado, nombre_empleado, apellido_empleado, telefono_empleado, correo_electronico_empleado, estado, id_tipo_empleado)
SELECT '0801199300003', 'Laura', 'Castro', '9922-3344', 'lcastro@vetcare.hn', 1, id_tipo_empleado
FROM tipo_empleado WHERE LOWER(nombre_tipo_empleado) LIKE '%recep%' LIMIT 1;

INSERT IGNORE INTO usuario (nombre_usuario, `contraseña_hash`, activo, num_identidad_empleado, id_rol)
SELECT 'vet', SHA2('vet123', 256), 1, '0801198800002', id_rol
FROM rol WHERE UPPER(nombre) = 'VETERINARIO' LIMIT 1;

INSERT IGNORE INTO usuario (nombre_usuario, `contraseña_hash`, activo, num_identidad_empleado, id_rol)
SELECT 'recepcion', SHA2('recep123', 256), 1, '0801199300003', id_rol
FROM rol WHERE UPPER(nombre) LIKE 'RECEP%' LIMIT 1;

-- B.2 Proveedores de demostración
INSERT INTO proveedor (nombre_proveedor, numero_proveedor, activo)
SELECT 'Distribuidora VetHN', '2234-5678', 1
WHERE NOT EXISTS (SELECT 1 FROM proveedor WHERE nombre_proveedor = 'Distribuidora VetHN');
INSERT INTO proveedor (nombre_proveedor, numero_proveedor, activo)
SELECT 'FarmaPet Centroamérica', '2290-1122', 1
WHERE NOT EXISTS (SELECT 1 FROM proveedor WHERE nombre_proveedor = 'FarmaPet Centroamérica');

-- B.3 Clientes y Pacientes (Mascotas) de demostración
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

-- B.4 Productos de demostración, existencias iniciales e imágenes relativas (28 productos)
INSERT INTO producto (nombre_producto, descripcion, tipo_medida, precio_venta, ruta_imagen, estado, proveedor_id_proveedor, categoria_producto_id_categoria_producto)
SELECT 'Alimento Premium Adulto 15kg', 'Nutrición balanceada para perros adultos', 'Bolsa 15kg', 1450.00,
       'imagenes_productos/prod_20261205_211224_379bcc21.png', 1,
       (SELECT id_proveedor FROM proveedor ORDER BY id_proveedor ASC LIMIT 1),
       (SELECT id_categoria_producto FROM categoria_producto WHERE nombre_categoria = 'Alimentos' LIMIT 1)
WHERE NOT EXISTS (SELECT 1 FROM producto WHERE nombre_producto = 'Alimento Premium Adulto 15kg');

INSERT INTO producto (nombre_producto, descripcion, tipo_medida, precio_venta, ruta_imagen, estado, proveedor_id_proveedor, categoria_producto_id_categoria_producto)
SELECT 'Shampoo Antipulgas 500ml', 'Fórmula suave hipoalergénica', 'Frasco', 320.00,
       'imagenes_productos/prod_20261208_101555_53cf630a.png', 1,
       (SELECT id_proveedor FROM proveedor ORDER BY id_proveedor ASC LIMIT 1),
       (SELECT id_categoria_producto FROM categoria_producto WHERE nombre_categoria = 'Higiene y Cuidado' LIMIT 1)
WHERE NOT EXISTS (SELECT 1 FROM producto WHERE nombre_producto = 'Shampoo Antipulgas 500ml');

INSERT INTO producto (nombre_producto, descripcion, tipo_medida, precio_venta, ruta_imagen, estado, proveedor_id_proveedor, categoria_producto_id_categoria_producto)
SELECT 'Pipeta Antiparasitaria', 'Protección mensual contra pulgas y garrapatas', 'Unidad', 280.00,
       'imagenes_productos/prod_20261208_101648_a844cc46.png', 1,
       (SELECT id_proveedor FROM proveedor ORDER BY id_proveedor ASC LIMIT 1),
       (SELECT id_categoria_producto FROM categoria_producto WHERE nombre_categoria = 'Farmacia' LIMIT 1)
WHERE NOT EXISTS (SELECT 1 FROM producto WHERE nombre_producto = 'Pipeta Antiparasitaria');

INSERT IGNORE INTO stock_almacen (cantidad_actual, fecha_actualizacion, stock_minimo, stock_maximo, producto_id_producto, activo)
SELECT 18, NOW(), 5.00, 50.00, id_producto, 1 FROM producto WHERE nombre_producto = 'Alimento Premium Adulto 15kg';
INSERT IGNORE INTO stock_almacen (cantidad_actual, fecha_actualizacion, stock_minimo, stock_maximo, producto_id_producto, activo)
SELECT 3, NOW(), 5.00, 40.00, id_producto, 1 FROM producto WHERE nombre_producto = 'Shampoo Antipulgas 500ml';
INSERT IGNORE INTO stock_almacen (cantidad_actual, fecha_actualizacion, stock_minimo, stock_maximo, producto_id_producto, activo)
SELECT 24, NOW(), 8.00, 60.00, id_producto, 1 FROM producto WHERE nombre_producto = 'Pipeta Antiparasitaria';

-- Helper temporal idempotente para los 25 productos demo con stock inicial y rutas relativas
DROP PROCEDURE IF EXISTS `sp_seed_producto_demo`;
DELIMITER $$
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

DROP PROCEDURE IF EXISTS `sp_seed_producto_demo`;

-- Sincronización de rutas relativas de imágenes para instalaciones existentes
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

-- B.5 Citas de demostración (solo si la tabla está vacía para no duplicar)
INSERT INTO cita (fecha_cita, hora_cita, motivo, observaciones, codigo_paciente, id_veterinario, id_estado_cita, id_usuario, activo)
SELECT CURDATE(), '09:00:00', 'Vacunación anual', 'Traer carnet', 'PAC0001',
       (SELECT id_veterinario FROM veterinario LIMIT 1),
       (SELECT id_estado_cita FROM estado_cita WHERE nombre_estado = 'Confirmada' LIMIT 1),
       (SELECT id_usuario FROM usuario WHERE activo = 1 ORDER BY id_usuario ASC LIMIT 1), 1
WHERE NOT EXISTS (SELECT 1 FROM cita);

INSERT INTO cita (fecha_cita, hora_cita, motivo, observaciones, codigo_paciente, id_veterinario, id_estado_cita, id_usuario, activo)
SELECT CURDATE(), '10:30:00', 'Revisión general', NULL, 'PAC0002',
       (SELECT id_veterinario FROM veterinario LIMIT 1),
       (SELECT id_estado_cita FROM estado_cita WHERE nombre_estado = 'Pendiente' LIMIT 1),
       (SELECT id_usuario FROM usuario WHERE activo = 1 ORDER BY id_usuario ASC LIMIT 1), 1
WHERE (SELECT COUNT(*) FROM cita) = 1;

INSERT INTO cita (fecha_cita, hora_cita, motivo, observaciones, codigo_paciente, id_veterinario, id_estado_cita, id_usuario, activo)
SELECT DATE_SUB(CURDATE(), INTERVAL 15 DAY), '14:00:00', 'Control dermatológico', 'Mejoría notable', 'PAC0003',
       (SELECT id_veterinario FROM veterinario LIMIT 1),
       (SELECT id_estado_cita FROM estado_cita WHERE nombre_estado = 'Completada' LIMIT 1),
       (SELECT id_usuario FROM usuario WHERE activo = 1 ORDER BY id_usuario ASC LIMIT 1), 1
WHERE (SELECT COUNT(*) FROM cita) = 2;

-- B.6 Facturas y Detalles de demostración
--     Respetan íntegramente los triggers y validaciones de apertura/cierre de caja:
--     abren una jornada demo, vinculan las 3 facturas históricas y cierran la caja
--     al finalizar (dejando 0 cajas abiertas para exigir apertura antes de facturar).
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
