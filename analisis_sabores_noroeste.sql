-- SABORES DEL NOROESTE: calidad de datos y rentabilidad de marketing
-- Autor: Samuel Marin Sanchez
-- Base de datos: sabores_noroeste.db (SQLite). Datos simulados.
-- El script se ejecuta de principio a fin sobre la base de datos original.


-- ==================================================================
-- 1. OBJETIVOS POR CANAL
-- ==================================================================

CREATE TABLE objetivos_kpi (
    canal_id INTEGER PRIMARY KEY,
    roas_objetivo REAL,
    cpa_maximo REAL
);

INSERT INTO objetivos_kpi (canal_id, roas_objetivo, cpa_maximo) VALUES
    (1, 4, 12),    -- Google Ads
    (2, 3, 15),    -- Meta Ads
    (3, 2.5, 18),  -- TikTok Ads
    (4, 8, 5),     -- Email
    (6, 2.5, 25);  -- Influencers

-- ==================================================================
-- 2. AUDITORIA DE CALIDAD DE DATOS
-- ==================================================================

-- 2.1. Clientes sin email y sin ciudad
SELECT COUNT(*) AS sin_email FROM clientes WHERE email IS NULL
UNION ALL
SELECT COUNT(*) AS sin_ciudad FROM clientes WHERE ciudad IS NULL;

-- 2.2. Emails con formato incorrecto
SELECT email
FROM clientes
WHERE email IS NOT NULL
  AND (email LIKE '%@%@%' OR email NOT LIKE '%_@_%._%' OR email LIKE '% %');

-- 2.3. Variantes de escritura de cada ciudad
SELECT ciudad, COUNT(*)
FROM clientes
GROUP BY ciudad
ORDER BY LOWER(TRIM(ciudad));

-- 2.4. Clientes duplicados (mismo email normalizado)
SELECT LOWER(TRIM(email)) AS email_limpio, COUNT(*) AS veces
FROM clientes
WHERE email IS NOT NULL
GROUP BY LOWER(TRIM(email))
HAVING COUNT(*) > 1;

-- 2.5. Pedidos de clientes que no existen (registros huerfanos)
SELECT pedidos.*
FROM pedidos
LEFT JOIN clientes ON pedidos.cliente_id = clientes.cliente_id
WHERE clientes.cliente_id IS NULL;

-- 2.6. Campanas con un canal que no existe
SELECT campanas.*
FROM campanas
LEFT JOIN canales ON campanas.canal_id = canales.canal_id
WHERE canales.canal_id IS NULL;

-- 2.7. Filas repetidas en el rendimiento diario
SELECT fecha, campana_id, impresiones, clics, coste, COUNT(*) AS veces
FROM rendimiento_diario
GROUP BY fecha, campana_id, impresiones, clics, coste
HAVING COUNT(*) > 1;

-- 2.8. Valores imposibles
-- a) Costes negativos
SELECT * FROM rendimiento_diario WHERE coste < 0;

-- b) Mas clics que impresiones
SELECT * FROM rendimiento_diario WHERE clics > impresiones;

-- c) Cantidades de 0 o menos
SELECT * FROM lineas_pedido WHERE cantidad <= 0;

-- d) Campanas que terminan antes de empezar o sin presupuesto
SELECT * FROM campanas WHERE fecha_fin < fecha_inicio OR presupuesto IS NULL;

-- 2.9. Pedidos con la fecha en otro formato
SELECT *
FROM pedidos
WHERE fecha NOT LIKE '____-__-__';

-- 2.10. Valores distintos del estado del pedido
SELECT estado, COUNT(*)
FROM pedidos
GROUP BY estado;

-- 2.11. Informe de calidad: tabla de incidencias
CREATE TABLE incidencias_calidad (
    tabla TEXT,
    problema TEXT,
    filas_afectadas INTEGER
);

INSERT INTO incidencias_calidad
SELECT 'clientes', 'email vacio', COUNT(*) FROM clientes WHERE email IS NULL;

INSERT INTO incidencias_calidad
SELECT 'clientes', 'ciudad vacia', COUNT(*) FROM clientes WHERE ciudad IS NULL;

INSERT INTO incidencias_calidad
SELECT 'clientes', 'email mal escrito', COUNT(*) FROM clientes
WHERE email IS NOT NULL
  AND (email LIKE '%@%@%' OR email NOT LIKE '%_@_%._%' OR email LIKE '% %');

INSERT INTO incidencias_calidad
SELECT 'clientes', 'cliente duplicado', COUNT(*) - COUNT(DISTINCT LOWER(TRIM(email)))
FROM clientes WHERE email IS NOT NULL;

INSERT INTO incidencias_calidad
SELECT 'pedidos', 'cliente que no existe', COUNT(*)
FROM pedidos
LEFT JOIN clientes ON pedidos.cliente_id = clientes.cliente_id
WHERE clientes.cliente_id IS NULL;

INSERT INTO incidencias_calidad
SELECT 'pedidos', 'fecha con formato incorrecto', COUNT(*) FROM pedidos WHERE fecha NOT LIKE '____-__-__';

INSERT INTO incidencias_calidad
SELECT 'pedidos', 'estado vacio o mal escrito', COUNT(*) FROM pedidos
WHERE estado IS NULL OR estado NOT IN ('completado', 'cancelado', 'devuelto');

INSERT INTO incidencias_calidad
SELECT 'campanas', 'canal no existe', COUNT(*)
FROM campanas
LEFT JOIN canales ON campanas.canal_id = canales.canal_id
WHERE canales.canal_id IS NULL;

INSERT INTO incidencias_calidad
SELECT 'campanas', 'sin presupuesto o fechas al reves', COUNT(*) FROM campanas
WHERE fecha_fin < fecha_inicio OR presupuesto IS NULL;

INSERT INTO incidencias_calidad
SELECT 'rendimiento_diario', 'coste negativo', COUNT(*) FROM rendimiento_diario WHERE coste < 0;

INSERT INTO incidencias_calidad
SELECT 'rendimiento_diario', 'mas clics que impresiones', COUNT(*) FROM rendimiento_diario WHERE clics > impresiones;

INSERT INTO incidencias_calidad
SELECT 'lineas_pedido', 'cantidad 0 o negativa', COUNT(*) FROM lineas_pedido WHERE cantidad <= 0;

INSERT INTO incidencias_calidad
SELECT 'rendimiento_diario', 'fila duplicada',
       COUNT(*) - (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM rendimiento_diario))
FROM rendimiento_diario;

SELECT * FROM incidencias_calidad;

-- 2.12. Vistas limpias (los datos originales no se modifican)
-- Decisiones de limpieza:
--   clientes: email en minusculas y sin espacios, ciudad bien escrita (vacias = 'Desconocida'),
--             marca email_valido (1/0) y un solo registro por email (me quedo con el id mas bajo).
--   pedidos: fechas dd/mm/aaaa pasadas a aaaa-mm-dd, estado en minusculas, fuera los pedidos sin estado
--            o de clientes que no existen, y los pedidos de clientes duplicados pasan al id original.
--   ventas: solo pedidos completados y cantidades mayores que 0, con importe, mes, ciudad, campana y canal.
--   rendimiento: sin filas repetidas, costes negativos pasados a positivo, fuera las filas con
--                mas clics que impresiones; el canal que no existe sale como 'Sin canal'.

-- Vista 1: clientes limpios (1180 filas)
CREATE VIEW v_clientes AS
SELECT cliente_id, nombre, LOWER(TRIM(email)) AS email,
       CASE WHEN email IS NOT NULL
             AND email NOT LIKE '%@%@%'
             AND email LIKE '%_@_%._%'
             AND email NOT LIKE '% %'
            THEN 1 ELSE 0
       END AS email_valido,
       CASE LOWER(TRIM(ciudad))
            WHEN 'albacete' THEN 'Albacete'
            WHEN 'alicante' THEN 'Alicante'
            WHEN 'barcelona' THEN 'Barcelona'
            WHEN 'caravaca de la cruz' THEN 'Caravaca de la Cruz'
            WHEN 'cartagena' THEN 'Cartagena'
            WHEN 'cieza' THEN 'Cieza'
            WHEN 'granada' THEN 'Granada'
            WHEN 'lorca' THEN 'Lorca'
            WHEN 'madrid' THEN 'Madrid'
            WHEN 'molina de segura' THEN 'Molina de Segura'
            WHEN 'murcia' THEN 'Murcia'
            WHEN 'valencia' THEN 'Valencia'
            WHEN 'yecla' THEN 'Yecla'
            ELSE COALESCE(TRIM(ciudad), 'Desconocida')
       END AS ciudad,
       fecha_alta,
       canal_id
FROM clientes
WHERE email IS NULL
   OR cliente_id IN (SELECT MIN(cliente_id)
                     FROM clientes
                     WHERE email IS NOT NULL
                     GROUP BY LOWER(TRIM(email)));

-- Vista 2: pedidos limpios (4490 filas)
CREATE VIEW v_pedidos AS
SELECT p.pedido_id,
       COALESCE((SELECT MIN(c2.cliente_id)
                 FROM clientes c1
                 JOIN clientes c2 ON LOWER(TRIM(c1.email)) = LOWER(TRIM(c2.email))
                 WHERE c1.cliente_id = p.cliente_id),
                p.cliente_id) AS cliente_id,
       CASE WHEN p.fecha LIKE '__/__/____'
            THEN substr(p.fecha, 7, 4) || '-' || substr(p.fecha, 4, 2) || '-' || substr(p.fecha, 1, 2)
            ELSE p.fecha
       END AS fecha,
       p.campana_id,
       LOWER(p.estado) AS estado
FROM pedidos p
WHERE p.estado IS NOT NULL
  AND p.cliente_id IN (SELECT cliente_id FROM clientes);

-- Vista 3: ventas listas para Power BI (7537 filas)
CREATE VIEW v_ventas AS
SELECT p.pedido_id,
       p.fecha,
       p.cliente_id,
       pr.nombre AS producto,
       pr.categoria,
       l.cantidad,
       l.precio_unitario,
       ROUND(l.cantidad * l.precio_unitario, 2) AS importe,
       strftime('%Y-%m', p.fecha) AS mes,
       cl.ciudad,
       COALESCE(cp.nombre, 'Sin campana') AS campana,
       COALESCE(ca.nombre, 'Sin canal') AS canal
FROM v_pedidos p
JOIN lineas_pedido l ON l.pedido_id = p.pedido_id
JOIN productos pr ON pr.producto_id = l.producto_id
LEFT JOIN v_clientes cl ON cl.cliente_id = p.cliente_id
LEFT JOIN campanas cp ON cp.campana_id = p.campana_id
LEFT JOIN canales ca ON ca.canal_id = cp.canal_id
WHERE p.estado = 'completado'
  AND l.cantidad > 0;

-- Vista 4: rendimiento de anuncios limpio (955 filas)
CREATE VIEW v_rendimiento AS
SELECT DISTINCT r.fecha,
       r.campana_id,
       r.impresiones,
       r.clics,
       ABS(r.coste) AS coste,
       strftime('%Y-%m', r.fecha) AS mes,
       cp.nombre AS campana,
       COALESCE(ca.nombre, 'Sin canal') AS canal
FROM rendimiento_diario r
LEFT JOIN campanas cp ON cp.campana_id = r.campana_id
LEFT JOIN canales ca ON ca.canal_id = cp.canal_id
WHERE r.clics <= r.impresiones;


-- ==================================================================
-- 3. PREGUNTAS DE NEGOCIO
-- ==================================================================

-- 3.1. Ingresos, pedidos y ticket medio
SELECT ROUND(SUM(importe), 2) AS ingresos,
       COUNT(DISTINCT pedido_id) AS pedidos,
       ROUND(SUM(importe) / COUNT(DISTINCT pedido_id), 2) AS ticket_medio
FROM v_ventas
WHERE fecha LIKE '2026%';
-- Resultado: 182.043,81 EUR de ingresos, 4062 pedidos, ticket medio de 44,82 EUR.

-- 3.2. Evolucion mensual
SELECT mes,
       ROUND(SUM(importe), 2) AS ingresos,
       COUNT(DISTINCT pedido_id) AS pedidos,
       ROUND(SUM(importe) / COUNT(DISTINCT pedido_id), 2) AS ticket_medio
FROM v_ventas
WHERE fecha LIKE '2026%'
GROUP BY mes
ORDER BY ingresos DESC;
-- Conclusion: noviembre vende mas del doble que cualquier otro mes (Black Friday y Navidad).

-- 3.3. KPIs por canal: CTR, CPC, ROAS y CPA
WITH anuncios AS (
    SELECT canal,
           SUM(coste) AS coste,
           SUM(impresiones) AS impresiones,
           SUM(clics) AS clics
    FROM v_rendimiento
    GROUP BY canal
),
ventas AS (
    SELECT canal,
           COUNT(DISTINCT pedido_id) AS pedidos,
           SUM(importe) AS ingresos
    FROM v_ventas
    GROUP BY canal
)
SELECT a.canal,
       ROUND(a.coste, 2) AS coste,
       a.impresiones,
       a.clics,
       ROUND(100.0 * a.clics / a.impresiones, 2) AS ctr,
       ROUND(a.coste / a.clics, 2) AS cpc,
       v.pedidos,
       ROUND(v.ingresos, 2) AS ingresos,
       ROUND(v.ingresos / a.coste, 2) AS roas,
       ROUND(a.coste / v.pedidos, 2) AS cpa
FROM anuncios a
LEFT JOIN ventas v ON v.canal = a.canal
WHERE a.canal <> 'Sin canal'
ORDER BY roas DESC;
-- Conclusion: Google Ads es el mejor canal de pago (ROAS 6,95). Influencers (CPA 49,98) y TikTok (CPA 38,18)
-- casi no recuperan la inversion: Influencers cuesta mas por pedido que el ticket medio (44,82).
-- Antes de mover presupuesto a Google Ads habria que mirar su ROAS marginal (saturacion del canal).

-- 3.4. ROAS real frente al objetivo de cada canal
WITH anuncios AS (
    SELECT canal, SUM(coste) AS coste
    FROM v_rendimiento
    GROUP BY canal
),
ventas AS (
    SELECT canal, SUM(importe) AS ingresos
    FROM v_ventas
    GROUP BY canal
)
SELECT a.canal,
       ROUND(v.ingresos / a.coste, 2) AS roas,
       o.roas_objetivo,
       CASE WHEN v.ingresos / a.coste >= o.roas_objetivo
            THEN 'Cumple'
            ELSE 'No cumple'
       END AS cumple
FROM anuncios a
JOIN ventas v        ON v.canal = a.canal
JOIN canales ca      ON ca.nombre = a.canal
JOIN objetivos_kpi o ON o.canal_id = ca.canal_id
ORDER BY roas DESC;
-- Conclusion: cumplen Email y Google Ads; no cumplen Meta Ads, Influencers ni TikTok Ads.

-- 3.5. Campanas de pago con ROAS por encima de la media
WITH anuncios AS (
    SELECT campana, canal, SUM(coste) AS coste
    FROM v_rendimiento
    WHERE canal NOT IN ('Email', 'SEO', 'Sin canal')
    GROUP BY campana, canal
),
ventas AS (
    SELECT campana, SUM(importe) AS ingresos
    FROM v_ventas
    GROUP BY campana
),
roas_campana AS (
    SELECT a.campana, a.canal, ROUND(v.ingresos / a.coste, 2) AS roas
    FROM anuncios a
    JOIN ventas v ON v.campana = a.campana
)
SELECT *
FROM roas_campana
WHERE roas > (SELECT AVG(roas) FROM roas_campana)
ORDER BY roas DESC;
-- Conclusion: 3 campanas de Google Ads y 1 de Meta (Rebajas enero). El problema de Meta no es el canal
-- entero sino algunas campanas (Black Friday - Meta tiene ROAS 0,93).

-- 3.6. Top 5 productos por ingresos
SELECT v.producto, ROUND(SUM(v.importe), 2) AS ingresos
FROM v_ventas v
GROUP BY producto
ORDER BY ingresos DESC
LIMIT 5;
-- Conclusion: 3 de los 5 productos que mas facturan son lotes; el n.1 es el Lote Navidad premium.

-- 3.7. Categoria con mas ingresos de cada mes
WITH ventas_mes AS (
    SELECT mes, categoria, ROUND(SUM(importe), 2) AS ingresos
    FROM v_ventas
    GROUP BY mes, categoria
)
SELECT vm.mes, vm.categoria, vm.ingresos
FROM ventas_mes vm
WHERE vm.ingresos = (SELECT MAX(ingresos)
                     FROM ventas_mes
                     WHERE mes = vm.mes)
ORDER BY vm.mes;
-- Conclusion: Vinos gana casi todos los meses; Lotes regalo gana en febrero (San Valentin), junio y noviembre.

-- 3.8. Segmentacion de clientes: VIP, Recurrente y Ocasional
WITH por_cliente AS (
    SELECT cliente_id,
           SUM(importe) AS gasto,
           COUNT(DISTINCT pedido_id) AS pedidos
    FROM v_ventas
    GROUP BY cliente_id
),
etiquetados AS (
    SELECT cliente_id,
           gasto,
           CASE WHEN gasto > 200 THEN 'VIP'
                WHEN pedidos >= 2 THEN 'Recurrente'
                ELSE 'Ocasional'
           END AS tipo
    FROM por_cliente
)
SELECT tipo,
       COUNT(*) AS clientes,
       ROUND(SUM(gasto), 2) AS ingresos
FROM etiquetados
GROUP BY tipo
ORDER BY ingresos DESC;
-- Conclusion: los VIP son el 31 % de los clientes y generan el 58 % de los ingresos (principio de Pareto).

-- 3.9. Pedidos de los ultimos 60 dias de datos
-- Con la fecha escrita a mano:
SELECT COUNT(v.pedido_id)
FROM v_pedidos v
WHERE v.fecha >= date('2026-11-30', '-60 days');

-- Mejor: con subconsulta, la ventana se mueve sola si entran datos nuevos
SELECT COUNT(v.pedido_id)
FROM v_pedidos v
WHERE v.fecha >= date((SELECT MAX(fecha) FROM v_pedidos), '-60 days');
-- Resultado: 1304 pedidos.

-- 3.10. Tabla dinamica: ingresos por categoria y trimestre
SELECT categoria,
       ROUND(SUM(CASE WHEN mes BETWEEN '2026-01' AND '2026-03' THEN importe ELSE 0 END), 2) AS T1,
       ROUND(SUM(CASE WHEN mes BETWEEN '2026-04' AND '2026-06' THEN importe ELSE 0 END), 2) AS T2,
       ROUND(SUM(CASE WHEN mes BETWEEN '2026-07' AND '2026-09' THEN importe ELSE 0 END), 2) AS T3,
       ROUND(SUM(CASE WHEN mes BETWEEN '2026-10' AND '2026-12' THEN importe ELSE 0 END), 2) AS T4
FROM v_ventas
GROUP BY categoria;

-- 3.11. Clientes e ingresos por ciudad
SELECT ciudad,
       COUNT(DISTINCT cliente_id) AS clientes_distintos,
       ROUND(SUM(importe), 2) AS ventas
FROM v_ventas v
GROUP BY ciudad
ORDER BY ventas DESC;
-- Conclusion: Murcia es el primer mercado (31 % de las ventas); Madrid es el tercero estando fuera de la region.
