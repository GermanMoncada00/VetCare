-- ============================================================================
-- VetCare - 10: Ampliación Idempotente de Especies, Razas/Variedades y
--               25 Productos de Demostración con Rutas Relativas PNG
-- Motor: MySQL 8.0+ | Esquema: vetcare
-- Reutiliza las especies existentes (Canino, Felino, Ave, Conejo) y evita
-- cualquier duplicación o alteración de IDs existentes.
-- ============================================================================

USE `vetcare`;

-- ----------------------------------------------------------------------------
-- 1. Ampliación de Especies (reutilizando Canino, Felino, Ave, Conejo)
-- ----------------------------------------------------------------------------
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
