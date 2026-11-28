-- 0. LIMPIEZA INICIAL (para poder ejecutar el script varias veces sin errores)
DROP SCHEMA IF EXISTS inventario CASCADE;
DROP SCHEMA IF EXISTS ventas CASCADE;
DROP SCHEMA IF EXISTS compras CASCADE;
DROP SCHEMA IF EXISTS personal CASCADE;
DROP SCHEMA IF EXISTS clientes CASCADE;

DO $$
DECLARE
    r TEXT;
BEGIN
    FOREACH r IN ARRAY ARRAY['user_inventario','user_ventas','user_compras','user_personal','user_clientes']
    LOOP
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN
            EXECUTE format('DROP OWNED BY %I', r);
            EXECUTE format('DROP ROLE %I', r);
        END IF;
    END LOOP;
END
$$;

-- 1. CREACIÓN DE SCHEMAS (5 esquemas)

CREATE SCHEMA inventario;
CREATE SCHEMA ventas;
CREATE SCHEMA compras;
CREATE SCHEMA personal;
CREATE SCHEMA clientes;

-- 2. CREACIÓN DE TABLAS (4 tablas por cada esquema)

-- INVENTARIO

CREATE TABLE inventario.categoria (
    id_categoria int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(50) NOT NULL UNIQUE,
    descripcion varchar(150)
);

CREATE TABLE inventario.origen (
    id_origen int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    region varchar(50) NOT NULL UNIQUE,
    pais varchar(50) NOT NULL
);

CREATE TABLE inventario.producto (
    id_producto int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(80) NOT NULL,
    id_categoria int NOT NULL REFERENCES inventario.categoria(id_categoria),
    id_origen int NOT NULL REFERENCES inventario.origen(id_origen),
    precio_kg numeric(8,2) NOT NULL CHECK (precio_kg > 0),
    stock_kg int NOT NULL DEFAULT 0 CHECK (stock_kg >= 0)
);

CREATE TABLE inventario.movimiento_inventario (
    id_movimiento int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_producto int NOT NULL REFERENCES inventario.producto(id_producto),
    tipo varchar(10) NOT NULL CHECK (tipo IN ('ENTRADA', 'SALIDA')),
    cantidad_kg int NOT NULL CHECK (cantidad_kg > 0),
    fecha date NOT NULL
);

-- VENTAS

CREATE TABLE ventas.metodo_pago (
    id_metodo int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(50) NOT NULL UNIQUE,
    comision numeric(4,2) NOT NULL DEFAULT 0
);

CREATE TABLE ventas.venta (
    id_venta int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fecha date NOT NULL,
    id_metodo int NOT NULL REFERENCES ventas.metodo_pago(id_metodo),
    cajero varchar(60) NOT NULL,
    total numeric(10,2) NOT NULL CHECK (total >= 0)
);

CREATE TABLE ventas.detalle_venta (
    id_detalle int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_venta int NOT NULL REFERENCES ventas.venta(id_venta),
    producto varchar(80) NOT NULL,
    cantidad_kg int NOT NULL CHECK (cantidad_kg > 0),
    precio_unitario numeric(8,2) NOT NULL CHECK (precio_unitario > 0)
);

CREATE TABLE ventas.devolucion (
    id_devolucion int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_venta int NOT NULL REFERENCES ventas.venta(id_venta),
    motivo varchar(150) NOT NULL,
    fecha date NOT NULL,
    monto numeric(8,2) NOT NULL CHECK (monto > 0)
);

-- COMPRAS

CREATE TABLE compras.proveedor (
    id_proveedor int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(80) NOT NULL UNIQUE,
    telefono varchar(15) NOT NULL,
    correo varchar(80) NOT NULL,
    ciudad varchar(50) NOT NULL
);

CREATE TABLE compras.orden_compra (
    id_orden int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_proveedor int NOT NULL REFERENCES compras.proveedor(id_proveedor),
    fecha date NOT NULL,
    estado varchar(15) NOT NULL CHECK (estado IN ('PENDIENTE','ENVIADA','RECIBIDA','CANCELADA')),
    total numeric(10,2) NOT NULL CHECK (total >= 0)
);

CREATE TABLE compras.detalle_orden (
    id_detalle int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_orden int NOT NULL REFERENCES compras.orden_compra(id_orden),
    producto varchar(80) NOT NULL,
    cantidad_kg int NOT NULL CHECK (cantidad_kg > 0),
    costo_unitario numeric(8,2) NOT NULL CHECK (costo_unitario > 0)
);

CREATE TABLE compras.factura_proveedor (
    id_factura int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_orden int NOT NULL REFERENCES compras.orden_compra(id_orden),
    folio varchar(20) NOT NULL,
    monto numeric(10,2) NOT NULL CHECK (monto > 0),
    pagada boolean NOT NULL DEFAULT FALSE
);

-- PERSONAL

CREATE TABLE personal.puesto (
    id_puesto int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(50) NOT NULL,
    sueldo_base numeric(8,2) NOT NULL CHECK (sueldo_base > 0)
);

CREATE TABLE personal.turno (
    id_turno int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(30) NOT NULL,
    hora_inicio time NOT NULL,
    hora_fin time NOT NULL
);

CREATE TABLE personal.empleado (
    id_empleado int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(50) NOT NULL,
    apellido varchar(50) NOT NULL,
    id_puesto int NOT NULL REFERENCES personal.puesto(id_puesto),
    id_turno int NOT NULL REFERENCES personal.turno(id_turno),
    fecha_registro date NOT NULL,
    telefono varchar(15) NOT NULL
);

CREATE TABLE personal.asistencia (
    id_asistencia int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_empleado int NOT NULL REFERENCES personal.empleado(id_empleado),
    fecha date NOT NULL,
    hora_entrada time NOT NULL,
    hora_salida time NOT NULL
);

-- CLIENTES

CREATE TABLE clientes.cliente (
    id_cliente int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre varchar(50) NOT NULL,
    apellido varchar(50) NOT NULL,
    telefono varchar(15) NOT NULL,
    correo varchar(80) NOT NULL UNIQUE
);

CREATE TABLE clientes.direccion (
    id_direccion int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_cliente int NOT NULL REFERENCES clientes.cliente(id_cliente),
    calle varchar(80) NOT NULL,
    localidad varchar(60) NOT NULL,
    municipio varchar(60) NOT NULL,
    estado varchar(50) NOT NULL
);

CREATE TABLE clientes.tarjeta_lealtad (
    id_tarjeta int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_cliente int NOT NULL UNIQUE REFERENCES clientes.cliente(id_cliente),
    puntos int NOT NULL DEFAULT 0 CHECK (puntos >= 0),
    fecha_alta date NOT NULL
);

CREATE TABLE clientes.pedido_especial (
    id_pedido int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_cliente int NOT NULL REFERENCES clientes.cliente(id_cliente),
    descripcion varchar(150) NOT NULL,
    fecha_entrega date NOT NULL,
    estado varchar(15) NOT NULL CHECK (estado IN ('PENDIENTE','LISTO','ENTREGADO'))
);

-- 3. CREACIÓN DE USUARIOS (5 usuarios)

CREATE USER user_inventario WITH PASSWORD 'inventario123';
CREATE USER user_ventas WITH PASSWORD 'ventas123';
CREATE USER user_compras WITH PASSWORD 'compras123';
CREATE USER user_personal WITH PASSWORD 'personal123';
CREATE USER user_clientes WITH PASSWORD 'clientes123';

-- 4. INSERTAR 10 REGISTROS DIFERENTES POR TABLA

-- INVENTARIO

INSERT INTO inventario.categoria (nombre, descripcion) VALUES
    ('Frutas', 'Frutas frescas de temporada'),
    ('Verduras', 'Verduras de hoja y raiz'),
    ('Hierbas', 'Hierbas aromaticas y culinarias'),
    ('Tuberculos', 'Papas, camotes y similares'),
    ('Citricos', 'Limones, naranjas y toronjas'),
    ('Chiles', 'Chiles frescos y secos'),
    ('Legumbres', 'Frijol, ejote y chicharo'),
    ('Frutos secos', 'Nueces, almendras y cacahuates'),
    ('Tropicales', 'Mango, pina y papaya'),
    ('Organicos', 'Productos sin agroquimicos');

INSERT INTO inventario.origen (region, pais) VALUES
    ('Veracruz', 'Mexico'),
    ('Michoacan', 'Mexico'),
    ('Sinaloa', 'Mexico'),
    ('Jalisco', 'Mexico'),
    ('Puebla', 'Mexico'),
    ('Chiapas', 'Mexico'),
    ('Oaxaca', 'Mexico'),
    ('Guanajuato', 'Mexico'),
    ('Chihuahua', 'Mexico'),
    ('Yucatan', 'Mexico');

INSERT INTO inventario.producto (nombre, id_categoria, id_origen, precio_kg, stock_kg) VALUES
    ('Manzana roja', 1, 9, 42.00, 120),
    ('Jitomate saladet', 2, 3, 28.00, 200),
    ('Cilantro', 3, 5, 18.00, 40),
    ('Papa blanca', 4, 8, 24.00, 300),
    ('Limon sin semilla', 5, 1, 30.00, 150),
    ('Chile serrano', 6, 7, 55.00, 60),
    ('Ejote', 7, 2, 38.00, 70),
    ('Nuez pecana', 8, 9, 280.00, 25),
    ('Mango Ataulfo', 9, 6, 35.00, 180),
    ('Lechuga organica', 10, 4, 32.00, 50);

INSERT INTO inventario.movimiento_inventario (id_producto, tipo, cantidad_kg, fecha) VALUES
    (1, 'ENTRADA', 100, '2026-11-01'),
    (2, 'ENTRADA', 150, '2026-11-02'),
    (3, 'SALIDA', 5, '2026-11-03'),
    (4, 'SALIDA', 20, '2026-11-04'),
    (5, 'ENTRADA', 80, '2026-11-05'),
    (6, 'SALIDA', 8, '2026-11-06'),
    (7, 'ENTRADA', 40, '2026-11-07'),
    (8, 'SALIDA', 3, '2026-11-08'),
    (9, 'ENTRADA', 120, '2026-11-09'),
    (10, 'SALIDA', 10, '2026-11-10');

-- VENTAS

INSERT INTO ventas.metodo_pago (nombre, comision) VALUES
    ('Efectivo', 0.00),
    ('Tarjeta debito', 1.50),
    ('Tarjeta credito', 2.50),
    ('Transferencia', 0.00),
    ('Vales de despensa', 3.00),
    ('Pago movil', 1.00),
    ('Cheque', 0.50),
    ('Monedero electronico', 0.80),
    ('Deposito', 0.00),
    ('Credito de la casa', 0.00);

INSERT INTO ventas.venta (fecha, id_metodo, cajero, total) VALUES
    ('2026-11-10', 1, 'Ana Lopez', 84.00),
    ('2026-11-10', 2, 'Ana Lopez', 112.00),
    ('2026-11-11', 1, 'Luis Perez', 54.00),
    ('2026-11-11', 3, 'Luis Perez', 96.00),
    ('2026-11-12', 4, 'Marta Ruiz', 330.00),
    ('2026-11-12', 5, 'Marta Ruiz', 165.00),
    ('2026-11-13', 6, 'Jose Diaz', 72.00),
    ('2026-11-13', 1, 'Jose Diaz', 280.00),
    ('2026-11-14', 8, 'Ana Lopez', 105.00),
    ('2026-11-14', 10, 'Luis Perez', 64.00);

INSERT INTO ventas.detalle_venta (id_venta, producto, cantidad_kg, precio_unitario) VALUES
    (1, 'Jitomate saladet', 3, 28.00),
    (2, 'Manzana roja', 2, 42.00),
    (3, 'Cilantro', 3, 18.00),
    (4, 'Papa blanca', 4, 24.00),
    (5, 'Chile serrano', 6, 55.00),
    (6, 'Limon sin semilla', 5, 30.00),
    (7, 'Ejote', 2, 38.00),
    (8, 'Nuez pecana', 1, 280.00),
    (9, 'Mango Ataulfo', 3, 35.00),
    (10, 'Lechuga organica', 2, 32.00);

INSERT INTO ventas.devolucion (id_venta, motivo, fecha, monto) VALUES
    (1, 'Jitomate muy maduro', '2026-11-11', 28.00),
    (2, 'Manzana golpeada', '2026-11-11', 42.00),
    (3, 'Cilantro marchito', '2026-11-12', 18.00),
    (4, 'Papa con moho', '2026-11-12', 24.00),
    (5, 'Chile equivocado', '2026-11-13', 55.00),
    (6, 'Limon seco', '2026-11-13', 30.00),
    (7, 'Ejote no fresco', '2026-11-14', 38.00),
    (8, 'Nuez rancia', '2026-11-14', 140.00),
    (9, 'Mango verde', '2026-11-15', 35.00),
    (10, 'Lechuga con plaga', '2026-11-15', 32.00);

-- COMPRAS

INSERT INTO compras.proveedor (nombre, telefono, correo, ciudad) VALUES
    ('Central de Abastos Norte', '8187654321', 'ventas@abastosnorte.mx', 'Monterrey'),
    ('Huertas del Sur', '9227654321', 'contacto@huertasdelsur.mx', 'Veracruz'),
    ('Campo Fresco', '3387654321', 'pedidos@campofresco.mx', 'Guadalajara'),
    ('Agricola Sinaloa', '6677654321', 'ventas@agricolasinaloa.mx', 'Culiacan'),
    ('Frutas del Valle', '4427654321', 'atencion@frutasdelvalle.mx', 'Queretaro'),
    ('Hortalizas Puebla', '2227654321', 'info@hortalizaspuebla.mx', 'Puebla'),
    ('Tropicales Chiapas', '9617654321', 'ventas@tropicaleschiapas.mx', 'Tuxtla Gutierrez'),
    ('Nogales de Chihuahua', '6147654321', 'contacto@nogaleschih.mx', 'Chihuahua'),
    ('Organicos Oaxaca', '9517654321', 'pedidos@organicosoaxaca.mx', 'Oaxaca'),
    ('Mayoreo Michoacan', '4437654321', 'ventas@mayoreomich.mx', 'Morelia');

INSERT INTO compras.orden_compra (id_proveedor, fecha, estado, total) VALUES
    (1, '2026-10-01', 'RECIBIDA', 4500.00),
    (2, '2026-10-05', 'RECIBIDA', 3200.00),
    (3, '2026-10-08', 'ENVIADA', 2800.00),
    (4, '2026-10-12', 'PENDIENTE', 1900.00),
    (5, '2026-10-15', 'CANCELADA', 2400.00),
    (6, '2026-10-18', 'RECIBIDA', 1500.00),
    (7, '2026-10-21', 'ENVIADA', 3600.00),
    (8, '2026-10-24', 'PENDIENTE', 5200.00),
    (9, '2026-10-27', 'RECIBIDA', 2100.00),
    (10, '2026-10-30', 'ENVIADA', 2900.00);

INSERT INTO compras.detalle_orden (id_orden, producto, cantidad_kg, costo_unitario) VALUES
    (1, 'Manzana roja', 300, 30.00),
    (2, 'Limon sin semilla', 160, 20.00),
    (3, 'Lechuga organica', 100, 22.00),
    (4, 'Jitomate saladet', 95, 20.00),
    (5, 'Papa blanca', 150, 16.00),
    (6, 'Cilantro', 100, 12.00),
    (7, 'Mango Ataulfo', 150, 24.00),
    (8, 'Nuez pecana', 26, 200.00),
    (9, 'Chile serrano', 60, 35.00),
    (10, 'Ejote', 110, 26.00);

INSERT INTO compras.factura_proveedor (id_orden, folio, monto, pagada) VALUES
    (1, 'FAC-0001', 4500.00, TRUE),
    (2, 'FAC-0002', 3200.00, TRUE),
    (3, 'FAC-0003', 2800.00, FALSE),
    (4, 'FAC-0004', 1900.00, FALSE),
    (5, 'FAC-0005', 2400.00, FALSE),
    (6, 'FAC-0006', 1500.00, TRUE),
    (7, 'FAC-0007', 3600.00, FALSE),
    (8, 'FAC-0008', 5200.00, FALSE),
    (9, 'FAC-0009', 2100.00, TRUE),
    (10, 'FAC-0010', 2900.00, FALSE);

-- PERSONAL

INSERT INTO personal.puesto (nombre, sueldo_base) VALUES
    ('Gerente', 15000.00),
    ('Cajero', 8000.00),
    ('Despachador', 7500.00),
    ('Almacenista', 8200.00),
    ('Repartidor', 7800.00),
    ('Encargado de frutas', 8500.00),
    ('Encargado de verduras', 8500.00),
    ('Limpieza', 7000.00),
    ('Comprador', 11000.00),
    ('Contador', 12000.00);

INSERT INTO personal.turno (nombre, hora_inicio, hora_fin) VALUES
    ('Matutino', '06:00', '14:00'),
    ('Vespertino', '14:00', '22:00'),
    ('Madrugada', '04:00', '12:00'),
    ('Mixto', '09:00', '17:00'),
    ('Fin de semana', '07:00', '15:00'),
    ('Medio turno AM', '06:00', '10:00'),
    ('Medio turno PM', '16:00', '20:00'),
    ('Reparto', '05:00', '13:00'),
    ('Festivos', '08:00', '16:00'),
    ('Cierre', '15:00', '23:00');

INSERT INTO personal.empleado (nombre, apellido, id_puesto, id_turno, fecha_registro, telefono) VALUES
    ('Carlos', 'Mendoza', 1, 4, '2024-01-15', '2291110001'),
    ('Ana', 'Lopez', 2, 1, '2024-03-10', '2291110002'),
    ('Luis', 'Perez', 3, 2, '2024-05-20', '2291110003'),
    ('Marta', 'Ruiz', 4, 3, '2024-07-01', '2291110004'),
    ('Jose', 'Diaz', 5, 8, '2024-08-12', '2291110005'),
    ('Laura', 'Garcia', 6, 1, '2025-01-08', '2291110006'),
    ('Pedro', 'Hernandez', 7, 1, '2025-02-14', '2291110007'),
    ('Rosa', 'Martinez', 8, 6, '2025-04-03', '2291110008'),
    ('Miguel', 'Torres', 9, 4, '2025-06-18', '2291110009'),
    ('Sofia', 'Ramirez', 10, 9, '2025-09-22', '2291110010');

INSERT INTO personal.asistencia (id_empleado, fecha, hora_entrada, hora_salida) VALUES
    (1, '2026-11-16', '09:00', '17:00'),
    (2, '2026-11-16', '06:00', '14:00'),
    (3, '2026-11-16', '14:00', '22:00'),
    (4, '2026-11-16', '04:00', '12:00'),
    (5, '2026-11-16', '05:00', '13:00'),
    (6, '2026-11-17', '06:05', '14:00'),
    (7, '2026-11-17', '06:00', '14:10'),
    (8, '2026-11-17', '06:00', '10:00'),
    (9, '2026-11-17', '09:15', '17:00'),
    (10, '2026-11-17', '08:00', '16:00');

-- CLIENTES

INSERT INTO clientes.cliente (nombre, apellido, telefono, correo) VALUES
    ('Maria', 'Fernandez', '2292220001', 'maria.fernandez@correo.mx'),
    ('Juan', 'Castillo', '2292220002', 'juan.castillo@correo.mx'),
    ('Elena', 'Vargas', '2292220003', 'elena.vargas@correo.mx'),
    ('Ricardo', 'Morales', '2292220004', 'ricardo.morales@correo.mx'),
    ('Paola', 'Ortiz', '2292220005', 'paola.ortiz@correo.mx'),
    ('Diego', 'Navarro', '2292220006', 'diego.navarro@correo.mx'),
    ('Lucia', 'Jimenez', '2292220007', 'lucia.jimenez@correo.mx'),
    ('Andres', 'Salazar', '2292220008', 'andres.salazar@correo.mx'),
    ('Carmen', 'Rios', '2292220009', 'carmen.rios@correo.mx'),
    ('Fernando', 'Cruz', '2292220010', 'fernando.cruz@correo.mx');

INSERT INTO clientes.direccion (id_cliente, calle, localidad, municipio, estado) VALUES
    (1, 'Av. Independencia 120', 'Centro', 'Veracruz', 'Veracruz'),
    (2, 'Calle Hidalgo 45', 'Boca del Rio', 'Boca del Rio', 'Veracruz'),
    (3, 'Blvd. Manuel Avila Camacho 300', 'Costa Verde', 'Boca del Rio', 'Veracruz'),
    (4, 'Calle Juarez 88', 'Centro', 'Veracruz', 'Veracruz'),
    (5, 'Av. Allende 210', 'Floresta', 'Veracruz', 'Veracruz'),
    (6, 'Calle Zaragoza 15', 'Centro', 'Medellin', 'Veracruz'),
    (7, 'Av. Cuauhtemoc 400', 'Reforma', 'Veracruz', 'Veracruz'),
    (8, 'Calle Morelos 77', 'Jardines', 'Alvarado', 'Veracruz'),
    (9, 'Av. Ruiz Cortines 150', 'Las Americas', 'Boca del Rio', 'Veracruz'),
    (10, 'Calle Madero 9', 'Centro', 'Veracruz', 'Veracruz');

INSERT INTO clientes.tarjeta_lealtad (id_cliente, puntos, fecha_alta) VALUES
    (1, 120, '2025-01-10'),
    (2, 45, '2025-02-15'),
    (3, 300, '2025-03-20'),
    (4, 0, '2025-04-25'),
    (5, 80, '2025-05-30'),
    (6, 210, '2025-06-05'),
    (7, 15, '2025-07-12'),
    (8, 500, '2025-08-18'),
    (9, 95, '2025-09-23'),
    (10, 60, '2025-10-28');

INSERT INTO clientes.pedido_especial (id_cliente, descripcion, fecha_entrega, estado) VALUES
    (1, 'Canasta de frutas para evento', '2026-11-20', 'PENDIENTE'),
    (2, '20 kg de jitomate para restaurante', '2026-11-18', 'LISTO'),
    (3, 'Charola de verduras para parrillada', '2026-11-17', 'ENTREGADO'),
    (4, '10 kg de limon para fonda', '2026-11-21', 'PENDIENTE'),
    (5, 'Frutas tropicales para desayuno', '2026-11-19', 'LISTO'),
    (6, '15 kg de papa para cocina economica', '2026-11-16', 'ENTREGADO'),
    (7, 'Verduras organicas surtidas', '2026-11-22', 'PENDIENTE'),
    (8, 'Mix de chiles para salsas', '2026-11-18', 'LISTO'),
    (9, '5 kg de nuez para pasteleria', '2026-11-23', 'PENDIENTE'),
    (10, 'Mango Ataulfo para evento', '2026-11-15', 'ENTREGADO');

-- 5. GESTIÓN DE PERMISOS (Control de Acceso)

/*
Se controla el acceso en 3 niveles:
    1) Por SCHEMA: a que schemas puede entrar cada usuario (USAGE)
    2) Por TABLA: en que tablas puede trabajar
    3) Por ACCION: que puede hacer ahi (SELECT, INSERT, UPDATE, DELETE)
*/

-- 5.1 Conexión a la base de datos
DO $$
BEGIN
    EXECUTE format('REVOKE ALL ON DATABASE %I FROM PUBLIC', current_database());
    EXECUTE format('GRANT CONNECT ON DATABASE %I TO user_inventario, user_ventas, user_compras, user_personal, user_clientes', current_database());
END
$$;

-- 5.2 Ocultar schemas por defecto
REVOKE ALL ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON SCHEMA inventario, ventas, compras, personal, clientes FROM PUBLIC;

-- 5.3 Permisos de entrada (USAGE) a los schemas
GRANT USAGE ON SCHEMA inventario TO user_inventario, user_ventas, user_compras;
GRANT USAGE ON SCHEMA ventas TO user_ventas;
GRANT USAGE ON SCHEMA compras TO user_compras, user_inventario;
GRANT USAGE ON SCHEMA personal TO user_personal;
GRANT USAGE ON SCHEMA clientes TO user_clientes, user_ventas;

-- 5.4 Permisos por tabla y acciones

-- user_inventario: encargado de almacen
GRANT SELECT, INSERT, UPDATE, DELETE ON inventario.categoria TO user_inventario;
GRANT SELECT, INSERT, UPDATE ON inventario.origen TO user_inventario;
GRANT SELECT, INSERT, UPDATE ON inventario.producto TO user_inventario;
GRANT SELECT, INSERT ON inventario.movimiento_inventario TO user_inventario;
GRANT SELECT ON compras.proveedor TO user_inventario;

-- user_ventas: cajeros
GRANT SELECT ON ventas.metodo_pago TO user_ventas;
GRANT SELECT, INSERT, UPDATE ON ventas.venta TO user_ventas;
GRANT SELECT, INSERT, UPDATE ON ventas.detalle_venta TO user_ventas;
GRANT SELECT, INSERT ON ventas.devolucion TO user_ventas;
GRANT SELECT ON inventario.producto TO user_ventas;
GRANT SELECT ON clientes.cliente TO user_ventas;

-- user_compras: encargado de compras
GRANT SELECT, INSERT, UPDATE, DELETE ON compras.proveedor TO user_compras;
GRANT SELECT, INSERT, UPDATE ON compras.orden_compra TO user_compras;
GRANT SELECT, INSERT, UPDATE, DELETE ON compras.detalle_orden TO user_compras;
GRANT SELECT, INSERT, UPDATE ON compras.factura_proveedor TO user_compras;
GRANT SELECT ON inventario.producto TO user_compras;

-- user_personal: recursos humanos
GRANT SELECT, INSERT, UPDATE ON personal.puesto TO user_personal;
GRANT SELECT, INSERT, UPDATE ON personal.turno TO user_personal;
GRANT SELECT, INSERT, UPDATE ON personal.empleado TO user_personal;
GRANT SELECT, INSERT ON personal.asistencia TO user_personal;

-- user_clientes: atencion a clientes
GRANT SELECT, INSERT, UPDATE ON clientes.cliente TO user_clientes;
GRANT SELECT, INSERT, UPDATE, DELETE ON clientes.direccion TO user_clientes;
GRANT SELECT, INSERT, UPDATE ON clientes.tarjeta_lealtad TO user_clientes;
GRANT SELECT, INSERT, UPDATE ON clientes.pedido_especial TO user_clientes;
