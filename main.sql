--Reporte de ventas  Totales
--CREATE OR REPLACE VIEW `Ventas.VentasCompletas` AS
WITH Ventas AS(  
(  
--Marca1
 WITH VentasMarca1 AS(
    WITH temp_nombres_asesor AS (
        SELECT  
            id_usuario,
            -- Asesor   
            TRIM(CONCAT(
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(NombreAsesor), ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_paterno, '-', ''), '.', '')), ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_materno, '-', ''), '.', '')), ' ')) AS word), ' ')))
            AS Asesor
        FROM EXTERNAL_QUERY("Mi_proyecto.marca1", "SELECT u.id_usuario, u.nombre AS NombreAsesor, u.apellido_paterno, u.apellido_materno FROM usuario AS u")
    ),
    temp_nombres_clientes AS (
        SELECT  
            id_cliente,
            -- Cliente
            TRIM(CONCAT( 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(nombre, ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_p, '-', ''), '.', '')), ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_m, '-', ''), '.', '')), ' ')) AS word), ' ')))
            AS Cliente
        FROM EXTERNAL_QUERY("Mi_proyecto.marca1", "SELECT c.id_cliente, c.nombre, c.apellido_p, c.apellido_m FROM cliente AS c")
    ),
    temp_desarrollos_marcas AS (
        SELECT
            id_desarrollo,
            nombre_desarrollo
        FROM EXTERNAL_QUERY("Mi_proyecto.marca1", "SELECT d.id_desarrollo, d.nombre_desarrollo FROM desarrollo AS d")
    ),
    estatusventas AS (
        SELECT
            id_status,
            nombre
        FROM EXTERNAL_QUERY("Mi_proyecto.marca1", "SELECT id_status, nombre FROM status_venta")
    ),
    temp_unidades AS (
        SELECT
            id_unidad,
            id_desarrollo,
            modelo,
            numero_unidad AS Unidad,
            metros_cuadrados_totales AS M2, 
            precio_metros_cuadrados,
            privada, 
            numero_etapa AS Etapa
        FROM EXTERNAL_QUERY("Mi_proyecto.marca1", "SELECT uni.id_desarrollo, uni.id_unidad, uni.privada, uni.numero_etapa, uni.numero_unidad, uni.modelo, uni.metros_cuadrados_totales, uni.precio_metros_cuadrados FROM unidades AS uni")
    ),
    temp_ventas AS (
        SELECT
            id_venta,
            id_usuario,
            id_cliente, 
            id_unidad,
            precio_venta AS PrecioVenta, 
            fecha_venta AS Proceso, 
            numero_acciones,
            aportacion_accion AS PU_Capital,
            aportacion_prim_accion AS PU_Prima,
            aportacion_accion_total AS Capital,
            aportacion_prim_accion_total AS Prima,
            total_pagado,
            saldo_total,
            numero_pagos, 
            fecha_carga_contrato,
            status_venta,
            fecha_cierre_venta AS Finalizado
        FROM EXTERNAL_QUERY("Mi_proyecto.marca1", "SELECT v.id_venta, v.id_unidad, NULLIF(v.fecha_cierre_venta, '0000-00-00') AS fecha_cierre_venta,  v.id_usuario, v.id_cliente, v.precio_venta, v.fecha_venta, v.numero_acciones, v.aportacion_accion, v.aportacion_prim_accion, v.status_venta, v.aportacion_accion_total, v.aportacion_prim_accion_total, v.total_pagado, v.status_venta AS status, v.saldo_total, v.numero_pagos, NULLIF(v.fecha_carga_contrato, '0000-00-00') AS fecha_carga_contrato FROM venta AS v WHERE status_venta  IN (7,8) ")
    ),
    temp_fecha_ingreso AS (
        SELECT
            DISTINCT id_venta,   
            MAX(NULLIF(fecha_ingreso, '0000-00-00')) OVER(PARTITION BY id_venta) AS fecha_ingreso
        FROM EXTERNAL_QUERY("Mi_proyecto.marca1", "SELECT id_venta, NULLIF(fecha_ingreso, '0000-00-00') AS fecha_ingreso FROM ingreso")
    ),
    temp_normalizacion_nombre AS (
        SELECT 
            -- Asesor
            id_usuario,
            TRIM(
                REPLACE(
                    REPLACE(
                        REPLACE(
                            REPLACE(
                                REPLACE(
                                    REPLACE(Asesor, 'Monterrey', ''), 'Miami', ''), 'Cdmx', ''), 'Marca2', ''), 'Interno', ''), 'Externo', '')) AS Asesor
        FROM temp_nombres_asesor
    )
    -- Consulta final
    SELECT

        tv.id_venta,
        va.Marca,
        va.Desarrollo,
        tu.Privada,
        tu.Etapa,
        tu.Unidad,  
        tu.Modelo, 
        tu.M2 AS M2,
        IFNULL(SAFE_DIVIDE(tv.PrecioVenta, tu.M2), 0) AS PrecioM2,
        tv.PrecioVenta,
        tnn.Asesor,
        ts.Sucursal,
        ts.Tipo,
        ts.Equipo,
        tnc.Cliente,
        tv.Proceso,
        tv.Finalizado,
        CASE 
            WHEN tv.status_venta = 8  THEN tfi.fecha_ingreso
            ELSE NULL 
        END AS Fecha,
        DATE_DIFF(DATE(tv.Finalizado), DATE(tv.Proceso), DAY) AS Dias,
        sv.nombre AS Estatus

    FROM temp_ventas AS tv
    LEFT JOIN temp_nombres_asesor AS tna ON tv.id_usuario = tna.id_usuario
    LEFT JOIN temp_nombres_clientes AS tnc ON tv.id_cliente = tnc.id_cliente
    LEFT JOIN temp_unidades AS tu ON tv.id_unidad = tu.id_unidad
    LEFT JOIN temp_desarrollos_marcas AS tdm ON tdm.id_desarrollo = tu.id_desarrollo
    LEFT JOIN temp_normalizacion_nombre AS tnn ON tnn.id_usuario = tv.id_usuario 
    LEFT JOIN temp_fecha_ingreso AS tfi ON tfi.id_venta = tv.id_venta
    LEFT JOIN estatusventas AS sv ON sv.id_status = tv.status_venta
    LEFT JOIN `Dimensiones.NombreDesarrollo` AS va ON va.id_nombre_desarrollo = tdm.nombre_desarrollo 
    LEFT JOIN `Dimensiones.NombresVendedores` AS ts ON ts.Vendedor = tnn.Asesor 
 ) SELECT * FROM VentasMarca1
-- ;

)UNION ALL(
--Marca2 
 WITH VentasMarca2 AS(
    WITH temp_nombres_asesor AS (
        SELECT  
            id_usuario,
            -- Asesor   
            TRIM(CONCAT(
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(NombreAsesor), ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_paterno, '-', ''), '.', '')), ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_materno, '-', ''), '.', '')), ' ')) AS word), ' ')))
            AS Asesor
        FROM EXTERNAL_QUERY("Mi_proyecto.Marca2", "SELECT u.id_usuario, u.nombre AS NombreAsesor, u.apellido_paterno, u.apellido_materno FROM usuario AS u")
    ),
    temp_nombres_clientes AS (
        SELECT  
            id_cliente,
            -- Cliente
            TRIM(CONCAT( 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(nombre, ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_p, '-', ''), '.', '')), ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_m, '-', ''), '.', '')), ' ')) AS word), ' ')))
            AS Cliente
        FROM EXTERNAL_QUERY("Mi_proyecto.Marca2", "SELECT c.id_cliente, c.nombre, c.apellido_p, c.apellido_m FROM cliente AS c")
    ),
    temp_desarrollos_marcas AS (
        SELECT
            id_desarrollo,
            nombre_desarrollo
        FROM EXTERNAL_QUERY("Mi_proyecto.Marca2", "SELECT d.id_desarrollo, d.nombre_desarrollo FROM desarrollo AS d")
    ),
    estatusventas AS (
        SELECT
            id_status,
            nombre
        FROM EXTERNAL_QUERY("Mi_proyecto.Marca2", "SELECT id_status, nombre FROM status_venta")
    ),
    temp_unidades AS (
        SELECT
            id_unidad,
            id_desarrollo,   
            numero_unidad AS Unidad,
            metros_cuadrados_totales AS M2, 
            precio_metros_cuadrados,
            privada, 
            numero_etapa AS Etapa
        FROM EXTERNAL_QUERY("Mi_proyecto.Marca2", "SELECT uni.id_desarrollo, uni.privada, uni.numero_etapa, uni.id_unidad, uni.numero_unidad, uni.modelo, uni.metros_cuadrados_totales, uni.precio_metros_cuadrados FROM unidades AS uni")
    ),
    temp_ventas AS (
        SELECT
            id_venta,
            id_usuario,
            id_cliente, 
            id_unidad,
            precio_venta AS PrecioVenta, 
            fecha_venta AS Proceso, 
            numero_acciones,
            aportacion_accion AS PU_Capital,
            aportacion_prim_accion AS PU_Prima,
            aportacion_accion_total AS Capital,
            aportacion_prim_accion_total AS Prima,
            total_pagado,
            saldo_total,
            numero_pagos, 
            fecha_carga_contrato,
            status_venta,
            fecha_cierre_venta AS Finalizado
        FROM EXTERNAL_QUERY("Mi_proyecto.Marca2", "SELECT v.id_venta, NULLIF(v.fecha_cierre_venta, '0000-00-00') AS fecha_cierre_venta, v.id_unidad, v.id_usuario, v.id_cliente, v.precio_venta, v.fecha_venta, v.numero_acciones, v.aportacion_accion, v.aportacion_prim_accion, v.status_venta, v.aportacion_accion_total, v.aportacion_prim_accion_total, v.total_pagado, v.status_venta AS status, v.saldo_total, v.numero_pagos, NULLIF(v.fecha_carga_contrato, '0000-00-00') AS fecha_carga_contrato FROM venta AS v WHERE status_venta  IN (7,8) ")
    ),
    temp_fecha_ingreso AS (
        SELECT
            DISTINCT id_venta,   
            MAX(NULLIF(fecha_ingreso, '0000-00-00')) OVER(PARTITION BY id_venta) AS fecha_ingreso
        FROM EXTERNAL_QUERY("Mi_proyecto.Marca2", "SELECT id_venta, NULLIF(fecha_ingreso, '0000-00-00') AS fecha_ingreso FROM ingreso")
    ),
    temp_normalizacion_nombre AS (
        SELECT 
            -- Asesor
            id_usuario,
            TRIM(
                REPLACE(
                    REPLACE(
                        REPLACE(
                            REPLACE(
                                REPLACE(
                                    REPLACE(Asesor, 'Monterrey', ''), 'Miami', ''), 'Cdmx', ''), 'Marca2', ''), 'Interno', ''), 'Externo', '')) AS Asesor
        FROM temp_nombres_asesor
    )
    -- Consulta final
    SELECT
        tv.id_venta,
        va.Marca,
        va.Desarrollo,
        va.Privada,
        tu.Etapa,
        tu.Unidad,  
        CASE
            WHEN va.Desarrollo = 'Solmio' THEN 'Accion'
            WHEN va.Desarrollo = 'Tortuga de mar' THEN 'Unidad'
            WHEN va.Desarrollo = 'Enterprise' THEN 'Unidad'
            WHEN va.Desarrollo = 'Oficinas corporativas' THEN 'Oficina'
            ELSE NULL 
        END AS Modelo,
        CASE 
            WHEN va.Desarrollo = 'Oficinas corporativas' THEN tu.M2
            WHEN va.Desarrollo = 'Solmio' THEN tv.numero_acciones
            WHEN va.Desarrollo = 'Enterprise' THEN tv.numero_acciones
            WHEN va.Desarrollo = 'Tortuga de mar' THEN tv.numero_acciones
            ELSE NULL 
        END AS M2,
        COALESCE(
            SAFE_DIVIDE(
                tv.PrecioVenta,
                CASE 
                    WHEN va.Desarrollo = 'Oficinas Corporativas' AND tu.M2 > 0 THEN tu.M2
                    WHEN va.Desarrollo IN ('Solmio', 'Enterprise', 'Tortuga de mar') 
                        AND tv.numero_acciones > 0 THEN tv.numero_acciones
                    ELSE NULL 
                END
            ),
            0
        ) AS PrecioM2, 
        tv.PrecioVenta,
        tnn.Asesor,
        ts.Sucursal,
        ts.Tipo,
        ts.Equipo,
        tnc.Cliente,
        tv.Proceso,
        tv.Finalizado,
        CASE 
            WHEN tv.status_venta = 8  THEN tfi.fecha_ingreso
            ELSE NULL 
        END AS Fecha,
        DATE_DIFF(DATE(tv.Finalizado), DATE(tv.Proceso), 
        DAY) AS Dias,
        sv.nombre AS Estatus

    FROM temp_ventas AS tv
    LEFT JOIN temp_nombres_asesor AS tna ON tv.id_usuario = tna.id_usuario
    LEFT JOIN temp_nombres_clientes AS tnc ON tv.id_cliente = tnc.id_cliente
    LEFT JOIN temp_unidades AS tu ON tv.id_unidad = tu.id_unidad
    LEFT JOIN temp_desarrollos_marcas AS tdm ON tdm.id_desarrollo = tu.id_desarrollo 
    LEFT JOIN temp_normalizacion_nombre AS tnn ON tnn.id_usuario = tv.id_usuario 
    LEFT JOIN temp_fecha_ingreso AS tfi ON tfi.id_venta = tv.id_venta
    LEFT JOIN estatusventas AS sv ON sv.id_status = tv.status_venta
    LEFT JOIN `Dimensiones.NombreDesarrollo` AS va ON va.id_nombre_desarrollo = tdm.nombre_desarrollo 
    LEFT JOIN `Dimensiones.NombresVendedores` AS ts ON ts.Vendedor = tnn.Asesor 
 )SELECT * FROM VentasMarca2    
-- ;

)UNION ALL(

-- Marca 3 
 WITH VentasMarca3 AS(
    WITH temp_nombres_asesor AS (
        SELECT  
            id_usuario,
            -- Asesor   
            TRIM(CONCAT(
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(NombreAsesor), ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_paterno, '-', ''), '.', '')), ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_materno, '-', ''), '.', '')), ' ')) AS word), ' ')))
            AS Asesor
        FROM EXTERNAL_QUERY("Mi_proyecto.marca3", "SELECT u.id_usuario, u.nombre AS NombreAsesor, u.apellido_paterno, u.apellido_materno FROM usuario AS u")
    ),
    temp_nombres_clientes AS (
        SELECT  
            id_cliente,
            -- Cliente
            TRIM(CONCAT( 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(nombre, ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_p, '-', ''), '.', '')), ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_m, '-', ''), '.', '')), ' ')) AS word), ' ')))
            AS Cliente
        FROM EXTERNAL_QUERY("Mi_proyecto.marca3", "SELECT c.id_cliente, c.nombre, c.apellido_p, c.apellido_m FROM cliente AS c")
    ),
    temp_desarrollos_marcas AS (
        SELECT
            id_desarrollo,
            nombre_desarrollo
        FROM EXTERNAL_QUERY("Mi_proyecto.marca3", "SELECT d.id_desarrollo, d.nombre_desarrollo FROM desarrollo AS d")
    ),
    estatusventas AS (
        SELECT
            id_status,
            nombre
        FROM EXTERNAL_QUERY("Mi_proyecto.marca3", "SELECT id_status, nombre FROM status_venta")
    ),
    temp_unidades AS (
        SELECT
            id_unidad,
            id_desarrollo, 
            modelo AS Modelo,
            numero_unidad AS Unidad,
            metros_cuadrados_totales AS M2, 
            precio_metros_cuadrados,
            privada, 
            numero_etapa AS Etapa
        FROM EXTERNAL_QUERY("Mi_proyecto.marca3", "SELECT uni.id_desarrollo, uni.privada, uni.numero_etapa, uni.id_unidad, uni.numero_unidad, uni.modelo, uni.metros_cuadrados_totales, uni.precio_metros_cuadrados FROM unidades AS uni")
    ),
    temp_ventas AS (
        SELECT
            id_venta,
            id_usuario,
            id_cliente, 
            id_unidad,
            precio_venta AS PrecioVenta,   
            fecha_venta AS Proceso, 
            numero_acciones,
            aportacion_accion AS PU_Capital,
            aportacion_prim_accion AS PU_Prima,
            aportacion_accion_total AS Capital,
            aportacion_prim_accion_total AS Prima,
            total_pagado,
            saldo_total,
            numero_pagos, 
            fecha_carga_contrato,
            status_venta,
            fecha_cierre_venta AS Finalizado

        FROM EXTERNAL_QUERY("Mi_proyecto.marca3", "SELECT v.id_venta, NULLIF(v.fecha_cierre_venta, '0000-00-00') AS fecha_cierre_venta, v.id_unidad, v.id_usuario, v.id_cliente, v.precio_venta, v.fecha_venta, v.numero_acciones, v.aportacion_accion, v.aportacion_prim_accion, v.status_venta, v.aportacion_accion_total, v.aportacion_prim_accion_total, v.total_pagado, v.status_venta AS status, v.saldo_total, v.numero_pagos, NULLIF(v.fecha_carga_contrato, '0000-00-00') AS fecha_carga_contrato FROM venta AS v WHERE v.status_venta IN (7,8)")

    ),
    temp_fecha_ingreso AS (
        SELECT
            DISTINCT id_venta,   
            MAX(NULLIF(fecha_ingreso, '0000-00-00')) OVER(PARTITION BY id_venta) AS fecha_ingreso
        FROM EXTERNAL_QUERY("Mi_proyecto.marca3", "SELECT id_venta, NULLIF(fecha_ingreso, '0000-00-00') AS fecha_ingreso FROM ingreso")
    ), 
    temp_normalizacion_nombre AS (
        SELECT 
            -- Asesor
            id_usuario,
            TRIM(
                REPLACE(
                    REPLACE(
                        REPLACE(
                            REPLACE(
                                REPLACE(
                                    REPLACE(Asesor, 'Monterrey', ''), 'Miami', ''), 'Cdmx', ''), 'Marca2', ''), 'Interno', ''), 'Externo', '')) AS Asesor
        FROM temp_nombres_asesor
    )
    -- Consulta final
    SELECT
        tv.id_venta,
        va.Marca,
        va.Desarrollo,
        tu.Privada,
        tu.Etapa,
        tu.Unidad,  
        tu.Modelo,
        tu.M2 AS M2,
        IFNULL(SAFE_DIVIDE(tv.PrecioVenta, tu.M2), 0) AS PrecioM2, 
        tv.PrecioVenta,
        tnn.Asesor,
        ts.Sucursal,
        ts.Tipo,
        ts.Equipo,
        tnc.Cliente,
        tv.Proceso,
        tv.Finalizado,
        CASE 
            WHEN tv.status_venta = 8  THEN tfi.fecha_ingreso
            ELSE NULL 
        END AS Fecha,
        DATE_DIFF(DATE(tv.Finalizado), DATE(tv.Proceso), DAY) AS Dias,
        sv.nombre AS Estatus

    FROM temp_ventas AS tv
    LEFT JOIN temp_nombres_asesor AS tna ON tv.id_usuario = tna.id_usuario
    LEFT JOIN temp_nombres_clientes AS tnc ON tv.id_cliente = tnc.id_cliente
    LEFT JOIN temp_unidades AS tu ON tv.id_unidad = tu.id_unidad
    LEFT JOIN temp_desarrollos_marcas AS tdm ON tdm.id_desarrollo = tu.id_desarrollo
    LEFT JOIN temp_normalizacion_nombre AS tnn ON tnn.id_usuario = tv.id_usuario  
    LEFT JOIN temp_fecha_ingreso AS tfi ON tfi.id_venta = tv.id_venta
    LEFT JOIN estatusventas AS sv ON sv.id_status = tv.status_venta
    LEFT JOIN `Dimensiones.NombreDesarrollo` AS va ON va.id_nombre_desarrollo = tdm.nombre_desarrollo 
    LEFT JOIN `Dimensiones.NombresVendedores` AS ts ON ts.Vendedor = tnn.Asesor 
 )SELECT * FROM VentasMarca3
  
)UNION ALL(

--Marca 4
 WITH Ventasmarca4 AS(
    WITH temp_nombres_asesor AS (
        SELECT  
            id_usuario,
            -- Asesor   
            TRIM(CONCAT(
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(NombreAsesor), ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_paterno, '-', ''), '.', '')), ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_materno, '-', ''), '.', '')), ' ')) AS word), ' ')))
            AS Asesor
        FROM EXTERNAL_QUERY("Mi_proyecto.marca4", "SELECT u.id_usuario, u.nombre AS NombreAsesor, u.apellido_paterno, u.apellido_materno FROM usuario AS u")
    ),
    temp_nombres_clientes AS (
        SELECT  
            id_cliente,
            -- Cliente
            TRIM(CONCAT( 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(nombre, ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_p, '-', ''), '.', '')), ' ')) AS word), ' '), ' ', 
                ARRAY_TO_STRING(ARRAY(SELECT INITCAP(word) FROM UNNEST(SPLIT(TRIM(REPLACE(REPLACE(apellido_m, '-', ''), '.', '')), ' ')) AS word), ' ')))
            AS Cliente
        FROM EXTERNAL_QUERY("Mi_proyecto.marca4", "SELECT c.id_cliente, c.nombre, c.apellido_p, c.apellido_m FROM cliente AS c")
    ),
    temp_desarrollos_marcas AS (
        SELECT
            id_desarrollo,
            nombre_desarrollo
        FROM EXTERNAL_QUERY("Mi_proyecto.marca4", "SELECT d.id_desarrollo, d.nombre_desarrollo FROM desarrollo AS d")
    ),
    estatusventas AS (
        SELECT
            id_status,
            nombre
        FROM EXTERNAL_QUERY("Mi_proyecto.marca4", "SELECT id_status, nombre FROM status_venta")
    ),
    temp_unidades AS (
        SELECT
            id_unidad,
            id_desarrollo, 
            modelo AS Modelo,
            numero_unidad AS Unidad,
            metros_cuadrados_totales AS M2, 
            precio_metros_cuadrados,
            privada, 
            numero_etapa AS Etapa
        FROM EXTERNAL_QUERY("Mi_proyecto.marca4", "SELECT uni.id_desarrollo, uni.numero_etapa, uni.id_unidad, uni.privada, uni.numero_unidad, uni.modelo, uni.metros_cuadrados_totales, uni.precio_metros_cuadrados FROM unidades AS uni")
    ),
    temp_ventas AS (
        SELECT
            id_venta,
            id_usuario,
            id_cliente, 
            id_unidad,
            precio_venta AS PrecioVenta,   
            fecha_venta AS Proceso, 
            numero_acciones,
            aportacion_accion AS PU_Capital,
            aportacion_prim_accion AS PU_Prima,
            aportacion_accion_total AS Capital,
            aportacion_prim_accion_total AS Prima,
            total_pagado,
            saldo_total,
            numero_pagos, 
            fecha_carga_contrato,
            status_venta,
            fecha_cierre_venta AS Finalizado

        FROM EXTERNAL_QUERY("Mi_proyecto.marca4", "SELECT v.id_venta, NULLIF(v.fecha_cierre_venta, '0000-00-00') AS fecha_cierre_venta, v.id_unidad, v.id_usuario, v.id_cliente, v.precio_venta, v.fecha_venta, v.numero_acciones, v.aportacion_accion, v.aportacion_prim_accion, v.status_venta, v.aportacion_accion_total, v.aportacion_prim_accion_total, v.total_pagado, v.status_venta AS status, v.saldo_total, v.numero_pagos, NULLIF(v.fecha_carga_contrato, '0000-00-00') AS fecha_carga_contrato FROM venta AS v WHERE v.status_venta IN (7,8)")

    ),
    temp_fecha_ingreso AS (
        SELECT
            DISTINCT id_venta,   
            MAX(NULLIF(fecha_ingreso, '0000-00-00')) OVER(PARTITION BY id_venta) AS fecha_ingreso
        FROM EXTERNAL_QUERY("Mi_proyecto.marca4", "SELECT id_venta, NULLIF(fecha_ingreso, '0000-00-00') AS fecha_ingreso FROM ingreso")
    ), 
    temp_normalizacion_nombre AS (
        SELECT 
            -- Asesor
            id_usuario,
            TRIM(
                REPLACE(
                    REPLACE(
                        REPLACE(
                            REPLACE(
                                REPLACE(
                                    REPLACE(Asesor, 'Monterrey', ''), 'Miami', ''), 'Cdmx', ''), 'Marca2', ''), 'Interno', ''), 'Externo', '')) AS Asesor
        FROM temp_nombres_asesor
    )
    -- Consulta final
    SELECT
        tv.id_venta,
        va.Marca,
        va.Desarrollo,
        tu.Privada,
        tu.Etapa,
        tu.Unidad,  
        tu.Modelo,
        tu.M2 AS M2,
        IFNULL(SAFE_DIVIDE(tv.PrecioVenta, tu.M2), 0) AS PrecioM2,
        tv.PrecioVenta,
        tnn.Asesor,
        ts.Sucursal,
        ts.Tipo,
        ts.Equipo,
        tnc.Cliente,
        tv.Proceso,
        tv.Finalizado,
        CASE 
            WHEN tv.status_venta = 8  THEN tfi.fecha_ingreso
            ELSE NULL 
        END AS Fecha,
        DATE_DIFF(DATE(tv.Finalizado), DATE(tv.Proceso), DAY) AS Dias,
        sv.nombre AS Estatus

    FROM temp_ventas AS tv
    LEFT JOIN temp_nombres_asesor AS tna ON tv.id_usuario = tna.id_usuario
    LEFT JOIN temp_nombres_clientes AS tnc ON tv.id_cliente = tnc.id_cliente
    LEFT JOIN temp_unidades AS tu ON tv.id_unidad = tu.id_unidad
    LEFT JOIN temp_desarrollos_marcas AS tdm ON tdm.id_desarrollo = tu.id_desarrollo
    LEFT JOIN temp_normalizacion_nombre AS tnn ON tnn.id_usuario = tv.id_usuario  
    LEFT JOIN temp_fecha_ingreso AS tfi ON tfi.id_venta = tv.id_venta
    LEFT JOIN estatusventas AS sv ON sv.id_status = tv.status_venta
    LEFT JOIN `Dimensiones.NombreDesarrollo` AS va ON va.id_nombre_desarrollo = tdm.nombre_desarrollo 
    LEFT JOIN `Dimensiones.NombresVendedores` AS ts ON ts.Vendedor = tnn.Asesor 
 ) SELECT * FROM Ventasmarca4v

-- ;

)
)
-- RESULTADO FINAL
SELECT  * FROM Ventas
