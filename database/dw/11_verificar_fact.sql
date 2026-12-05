USE AnalisisOpinionesDW;

-- A) Conteo: esperadas vs cargadas vs faltantes vs sobrantes
SELECT (SELECT COUNT(*) FROM AnalisisOpinionesClientes.Opiniones) AS Esperadas,
       (SELECT COUNT(*) FROM FactOpinion) AS TotalFact,
       (SELECT COUNT(*) FROM AnalisisOpinionesClientes.Opiniones o
        WHERE NOT EXISTS (SELECT 1 FROM FactOpinion f WHERE f.IdOpinionOrigen = o.IdOpinion)) AS Faltantes,
       (SELECT COUNT(*) FROM FactOpinion f
        WHERE NOT EXISTS (SELECT 1 FROM AnalisisOpinionesClientes.Opiniones o WHERE o.IdOpinion = f.IdOpinionOrigen)) AS Sobrantes;

-- B) Duplicados por opinion de origen (debe salir vacio)
SELECT IdOpinionOrigen, COUNT(*) AS Veces
FROM FactOpinion
GROUP BY IdOpinionOrigen
HAVING COUNT(*) > 1;

-- C) Llaves huerfanas hacia cada dimension (todo en 0)
SELECT (SELECT COUNT(*) FROM FactOpinion f LEFT JOIN DimProducto d ON d.SkProducto = f.SkProducto WHERE d.SkProducto IS NULL) AS SinProducto,
       (SELECT COUNT(*) FROM FactOpinion f LEFT JOIN DimCliente d ON d.SkCliente = f.SkCliente WHERE d.SkCliente IS NULL) AS SinCliente,
       (SELECT COUNT(*) FROM FactOpinion f LEFT JOIN DimFecha d ON d.SkFecha = f.SkFecha WHERE d.SkFecha IS NULL) AS SinFecha,
       (SELECT COUNT(*) FROM FactOpinion f LEFT JOIN DimFuente d ON d.SkFuente = f.SkFuente WHERE d.SkFuente IS NULL) AS SinFuente,
       (SELECT COUNT(*) FROM FactOpinion f LEFT JOIN DimClasificacion d ON d.SkClasificacion = f.SkClasificacion WHERE d.SkClasificacion IS NULL) AS SinClasificacion,
       (SELECT COUNT(*) FROM FactOpinion f LEFT JOIN DimEvento d ON d.SkEvento = f.SkEvento WHERE d.SkEvento IS NULL) AS SinEvento;

-- D) Datos del fact distintos a los del origen (debe ser 0)
SELECT COUNT(*) AS FilasDistintasAlOrigen
FROM FactOpinion f
JOIN AnalisisOpinionesClientes.Opiniones o ON o.IdOpinion = f.IdOpinionOrigen
JOIN DimProducto dp ON dp.SkProducto = f.SkProducto
JOIN DimFuente dfu ON dfu.SkFuente = f.SkFuente
LEFT JOIN DimCliente dc ON dc.SkCliente = f.SkCliente
WHERE NOT (f.CodigoExterno <=> o.IdExterno
       AND f.FechaHora <=> o.Fecha
       AND f.Comentario <=> o.Comentario
       AND f.PuntajeSatisfaccion <=> o.PuntajeSatisfaccion
       AND dp.IdProductoOrigen <=> o.IdProducto
       AND dfu.IdFuenteOrigen <=> o.IdFuente
       AND dc.IdClienteOrigen <=> o.IdCliente);

-- E) Clasificacion distinta a la regla (debe ser 0)
SELECT COUNT(*) AS ClasificacionIncorrecta
FROM FactOpinion f
JOIN AnalisisOpinionesClientes.Opiniones o ON o.IdOpinion = f.IdOpinionOrigen
WHERE f.SkClasificacion <> CASE
          WHEN o.Clasificacion = 'Positiva' THEN 1
          WHEN o.Clasificacion = 'Neutra' THEN 2
          WHEN o.Clasificacion = 'Negativa' THEN 3
          WHEN o.PuntajeSatisfaccion >= 4 THEN 1
          WHEN o.PuntajeSatisfaccion = 3 THEN 2
          WHEN o.PuntajeSatisfaccion <= 2 THEN 3
          ELSE 4
      END;

-- F) Distribucion por metodo y por clasificacion
SELECT f.MetodoClasificacion, c.Nombre AS Clasificacion, COUNT(*) AS Opiniones
FROM FactOpinion f
JOIN DimClasificacion c ON c.SkClasificacion = f.SkClasificacion
GROUP BY f.MetodoClasificacion, c.Nombre
ORDER BY f.MetodoClasificacion, c.Nombre;

-- G) Opiniones por tipo de fuente
SELECT s.TipoFuente, COUNT(*) AS Opiniones
FROM FactOpinion f
JOIN DimFuente s ON s.SkFuente = f.SkFuente
GROUP BY s.TipoFuente
ORDER BY s.TipoFuente;

-- H) Muestra de 5 filas (comentario recortado)
SELECT f.SkOpinion, f.IdOpinionOrigen, f.CodigoExterno, f.SkProducto, f.SkCliente, f.SkFecha,
       f.SkFuente, f.SkClasificacion, f.SkEvento, f.PuntajeSatisfaccion, f.MetodoClasificacion,
       LEFT(f.Comentario, 30) AS Comentario
FROM FactOpinion f
ORDER BY f.SkOpinion
LIMIT 5;
