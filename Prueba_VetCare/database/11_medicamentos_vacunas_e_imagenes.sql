-- ============================================================================
-- VetCare - 11: Catálogo de 10 Medicamentos y 10 Vacunas más usadas en
--               clínicas veterinarias + sincronización de rutas de imágenes
--               actualizadas de productos (idempotente, sin duplicados).
-- Motor: MySQL 8.0+ | Esquema: vetcare
-- ============================================================================

USE `vetcare`;

-- ----------------------------------------------------------------------------
-- 1. 10 Medicamentos más usados en clínicas veterinarias (sin duplicados)
-- ----------------------------------------------------------------------------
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
