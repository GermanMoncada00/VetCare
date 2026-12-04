-- ============================================================================
-- VetCare - 06: Datos Semilla Iniciales (Idempotente)
-- Incluye catálogos básicos, usuario administrador (admin / admin123) y
-- datos de demostración para visualizar el Dashboard (KPIs, Línea y Barras).
-- ============================================================================

USE `vetcare`;

-- 1. Catálogos básicos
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

INSERT INTO factura (fecha_emision, subtotal, impuesto, descuento, total, id_cliente, id_consulta, id_estado_factura, id_metodo_pago, activo)
SELECT DATE_SUB(NOW(), INTERVAL 2 MONTH), 1600.00, 240.00, 0.00, 1840.00, '0801199501001', NULL,
       (SELECT id_estado_factura FROM estado_factura WHERE descripcion_estado = 'Pagada' LIMIT 1),
       (SELECT id_metodo_pago FROM metodo_pago WHERE nombre_metodo = 'Efectivo' LIMIT 1), 1
WHERE NOT EXISTS (SELECT 1 FROM factura);

INSERT INTO factura (fecha_emision, subtotal, impuesto, descuento, total, id_cliente, id_consulta, id_estado_factura, id_metodo_pago, activo)
SELECT DATE_SUB(NOW(), INTERVAL 1 MONTH), 2450.00, 367.50, 50.00, 2767.50, '0801199802002', NULL,
       (SELECT id_estado_factura FROM estado_factura WHERE descripcion_estado = 'Pagada' LIMIT 1),
       (SELECT id_metodo_pago FROM metodo_pago WHERE nombre_metodo = 'Tarjeta de Crédito/Débito' LIMIT 1), 1
WHERE (SELECT COUNT(*) FROM factura) = 1;

INSERT INTO factura (fecha_emision, subtotal, impuesto, descuento, total, id_cliente, id_consulta, id_estado_factura, id_metodo_pago, activo)
SELECT NOW(), 3200.00, 480.00, 0.00, 3680.00, '0801199203003', NULL,
       (SELECT id_estado_factura FROM estado_factura WHERE descripcion_estado = 'Pagada' LIMIT 1),
       (SELECT id_metodo_pago FROM metodo_pago WHERE nombre_metodo = 'Transferencia Bancaria' LIMIT 1), 1
WHERE (SELECT COUNT(*) FROM factura) = 2;

-- Detalles de muestra para el gráfico de Top Servicios
INSERT INTO detalle_factura (cantidad, precio_unitario, descuento, impuesto, id_tipo_item, id_servicio, id_factura, producto_id_producto, activo)
SELECT 2, 450.00, 0.00, 135.00,
       (SELECT id_tipo_item FROM tipo_item WHERE item_descripcion = 'Servicio' LIMIT 1),
       (SELECT id_servicio FROM servicio WHERE nombre_servicio = 'Consulta General' LIMIT 1),
       (SELECT MIN(id_factura) FROM factura), NULL, 1
WHERE NOT EXISTS (SELECT 1 FROM detalle_factura) AND EXISTS (SELECT 1 FROM factura);

INSERT INTO detalle_factura (cantidad, precio_unitario, descuento, impuesto, id_tipo_item, id_servicio, id_factura, producto_id_producto, activo)
SELECT 3, 600.00, 0.00, 270.00,
       (SELECT id_tipo_item FROM tipo_item WHERE item_descripcion = 'Servicio' LIMIT 1),
       (SELECT id_servicio FROM servicio WHERE nombre_servicio = 'Vacunación Anual' LIMIT 1),
       (SELECT MAX(id_factura) FROM factura), NULL, 1
WHERE (SELECT COUNT(*) FROM detalle_factura) = 1 AND EXISTS (SELECT 1 FROM factura);

INSERT INTO detalle_factura (cantidad, precio_unitario, descuento, impuesto, id_tipo_item, id_servicio, id_factura, producto_id_producto, activo)
SELECT 2, 550.00, 0.00, 165.00,
       (SELECT id_tipo_item FROM tipo_item WHERE item_descripcion = 'Servicio' LIMIT 1),
       (SELECT id_servicio FROM servicio WHERE nombre_servicio = 'Baño y Grooming' LIMIT 1),
       (SELECT MAX(id_factura) FROM factura), NULL, 1
WHERE (SELECT COUNT(*) FROM detalle_factura) = 2 AND EXISTS (SELECT 1 FROM factura);
