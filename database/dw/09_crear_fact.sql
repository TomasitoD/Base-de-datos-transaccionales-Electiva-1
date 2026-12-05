USE AnalisisOpinionesDW;

-- Sexta dimension del diseno (dim_evento): solo el miembro fijo "Sin evento".
CREATE TABLE IF NOT EXISTS DimEvento (
    SkEvento INT NOT NULL AUTO_INCREMENT,
    Nombre VARCHAR(120) NOT NULL,
    TipoEvento VARCHAR(50) NULL,
    FechaInicio DATE NULL,
    FechaFin DATE NULL,
    CONSTRAINT pk_dimevento PRIMARY KEY (SkEvento),
    CONSTRAINT uq_dimevento_nombre UNIQUE (Nombre),
    CONSTRAINT ck_dimevento_rango CHECK (FechaFin IS NULL OR FechaInicio IS NULL OR FechaFin >= FechaInicio)
);

INSERT INTO DimEvento (Nombre)
SELECT 'Sin evento'
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM DimEvento e WHERE e.Nombre = 'Sin evento');

-- Tabla de hechos: una fila por opinion (grano del diseno hecho_opinion).
CREATE TABLE IF NOT EXISTS FactOpinion (
    SkOpinion BIGINT NOT NULL AUTO_INCREMENT,
    IdOpinionOrigen BIGINT NOT NULL,
    CodigoExterno VARCHAR(50) NOT NULL,
    SkProducto INT NOT NULL,
    SkCliente INT NOT NULL,
    SkFecha INT NOT NULL,
    SkFuente INT NOT NULL,
    SkClasificacion TINYINT NOT NULL,
    SkEvento INT NOT NULL,
    FechaHora DATETIME NOT NULL,
    Comentario MEDIUMTEXT NOT NULL,
    PuntajeSatisfaccion TINYINT UNSIGNED NULL,
    MetodoClasificacion VARCHAR(12) NOT NULL,
    CONSTRAINT pk_factopinion PRIMARY KEY (SkOpinion),
    CONSTRAINT uq_factopinion_origen UNIQUE (IdOpinionOrigen),
    CONSTRAINT fk_fact_producto FOREIGN KEY (SkProducto) REFERENCES DimProducto (SkProducto),
    CONSTRAINT fk_fact_cliente FOREIGN KEY (SkCliente) REFERENCES DimCliente (SkCliente),
    CONSTRAINT fk_fact_fecha FOREIGN KEY (SkFecha) REFERENCES DimFecha (SkFecha),
    CONSTRAINT fk_fact_fuente FOREIGN KEY (SkFuente) REFERENCES DimFuente (SkFuente),
    CONSTRAINT fk_fact_clasificacion FOREIGN KEY (SkClasificacion) REFERENCES DimClasificacion (SkClasificacion),
    CONSTRAINT fk_fact_evento FOREIGN KEY (SkEvento) REFERENCES DimEvento (SkEvento),
    CONSTRAINT ck_fact_puntaje CHECK (PuntajeSatisfaccion IS NULL OR PuntajeSatisfaccion BETWEEN 1 AND 5),
    CONSTRAINT ck_fact_comentario CHECK (CHAR_LENGTH(TRIM(Comentario)) > 0),
    CONSTRAINT ck_fact_metodo CHECK (MetodoClasificacion IN ('Original', 'Por puntaje', 'Pendiente')),
    CONSTRAINT ck_fact_fecha CHECK (SkFecha = YEAR(FechaHora) * 10000 + MONTH(FechaHora) * 100 + DAY(FechaHora)),
    INDEX ix_fact_producto_fecha (SkProducto, SkFecha),
    INDEX ix_fact_cliente (SkCliente),
    INDEX ix_fact_fuente (SkFuente),
    INDEX ix_fact_clasificacion (SkClasificacion),
    INDEX ix_fact_evento (SkEvento)
);

SELECT TABLE_NAME AS Tabla, TABLE_ROWS AS FilasAprox
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'AnalisisOpinionesDW'
ORDER BY TABLE_NAME;
