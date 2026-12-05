USE AnalisisOpinionesDW;

START TRANSACTION;

-- 1) Que hay en el origen y que ya esta en el fact
SET @origen = (SELECT COUNT(*) FROM AnalisisOpinionesClientes.Opiniones);
SET @antes = (SELECT COUNT(*) FROM FactOpinion);
SET @ya_cargadas = (SELECT COUNT(*)
                    FROM AnalisisOpinionesClientes.Opiniones o
                    WHERE EXISTS (SELECT 1 FROM FactOpinion f WHERE f.IdOpinionOrigen = o.IdOpinion));
SET @candidatas = @origen - @ya_cargadas;

-- 2) Solo se cargan las opiniones nuevas (NOT EXISTS) que tienen llave valida en las 6 dimensiones
INSERT INTO FactOpinion
    (IdOpinionOrigen, CodigoExterno, SkProducto, SkCliente, SkFecha, SkFuente,
     SkClasificacion, SkEvento, FechaHora, Comentario, PuntajeSatisfaccion, MetodoClasificacion)
SELECT o.IdOpinion,
       o.IdExterno,
       dp.SkProducto,
       COALESCE(dc.SkCliente, sc.SkCliente),
       dfe.SkFecha,
       dfu.SkFuente,
       CASE
           WHEN o.Clasificacion = 'Positiva' THEN 1
           WHEN o.Clasificacion = 'Neutra' THEN 2
           WHEN o.Clasificacion = 'Negativa' THEN 3
           WHEN o.PuntajeSatisfaccion >= 4 THEN 1
           WHEN o.PuntajeSatisfaccion = 3 THEN 2
           WHEN o.PuntajeSatisfaccion <= 2 THEN 3
           ELSE 4
       END,
       ev.SkEvento,
       o.Fecha,
       o.Comentario,
       o.PuntajeSatisfaccion,
       CASE
           WHEN o.Clasificacion IS NOT NULL THEN 'Original'
           WHEN o.PuntajeSatisfaccion IS NOT NULL THEN 'Por puntaje'
           ELSE 'Pendiente'
       END
FROM AnalisisOpinionesClientes.Opiniones o
JOIN DimProducto dp ON dp.IdProductoOrigen = o.IdProducto
JOIN DimFuente dfu ON dfu.IdFuenteOrigen = o.IdFuente
JOIN DimFecha dfe ON dfe.Fecha = DATE(o.Fecha)
LEFT JOIN DimCliente dc ON dc.IdClienteOrigen = o.IdCliente
JOIN DimCliente sc ON sc.CodigoExterno = 'SIN_CLIENTE'
JOIN DimEvento ev ON ev.Nombre = 'Sin evento'
WHERE NOT EXISTS (SELECT 1 FROM FactOpinion f WHERE f.IdOpinionOrigen = o.IdOpinion)
  AND (o.IdCliente IS NULL OR dc.SkCliente IS NOT NULL)
ORDER BY o.IdOpinion;

SET @insertadas = (SELECT COUNT(*) FROM FactOpinion) - @antes;
SET @descartadas = @candidatas - @insertadas;

-- 3) Resumen de la carga
SELECT @origen AS OpinionesOrigen,
       @ya_cargadas AS YaCargadas,
       @candidatas AS Candidatas,
       @insertadas AS Insertadas,
       @descartadas AS Descartadas,
       (SELECT COUNT(*) FROM FactOpinion) AS TotalFact;

-- 4) Motivo de las descartadas (todo en 0 si no se descarto nada)
SELECT COALESCE(SUM(dp.SkProducto IS NULL), 0) AS SinProducto,
       COALESCE(SUM(dfu.SkFuente IS NULL), 0) AS SinFuente,
       COALESCE(SUM(dfe.SkFecha IS NULL), 0) AS SinFecha,
       COALESCE(SUM(o.IdCliente IS NOT NULL AND dc.SkCliente IS NULL), 0) AS ClienteInformadoSinDimension
FROM AnalisisOpinionesClientes.Opiniones o
LEFT JOIN DimProducto dp ON dp.IdProductoOrigen = o.IdProducto
LEFT JOIN DimFuente dfu ON dfu.IdFuenteOrigen = o.IdFuente
LEFT JOIN DimFecha dfe ON dfe.Fecha = DATE(o.Fecha)
LEFT JOIN DimCliente dc ON dc.IdClienteOrigen = o.IdCliente
WHERE NOT EXISTS (SELECT 1 FROM FactOpinion f WHERE f.IdOpinionOrigen = o.IdOpinion);

COMMIT;
