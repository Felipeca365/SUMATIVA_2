
/* CASO 1: REPORTERÍA DE ASESORÍAS */

SELECT
    p.id_profesional          AS ID,
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre AS PROFESIONAL,
    b.nro_asesoria_banca      AS NRO_ASESORIA_BANCA,
    b.monto_total_banca       AS MONTO_TOTAL_BANCA,
    r.nro_asesoria_retail     AS NRO_ASESORIA_RETAIL,
    r.monto_total_retail      AS MONTO_TOTAL_RETAIL,
    (b.nro_asesoria_banca + r.nro_asesoria_retail) AS TOTAL_ASESORIAS,
    (b.monto_total_banca + r.monto_total_retail)   AS TOTAL_HONORARIOS
FROM profesional p
JOIN (
        SELECT
            a.id_profesional,
            COUNT(*) AS nro_asesoria_banca,
            ROUND(SUM(a.honorario)) AS monto_total_banca
        FROM asesoria a
        JOIN empresa e ON a.cod_empresa = e.cod_empresa
        WHERE e.cod_sector = 3
        GROUP BY a.id_profesional
     ) b ON p.id_profesional = b.id_profesional
JOIN (
        SELECT
            a.id_profesional,
            COUNT(*) AS nro_asesoria_retail,
            ROUND(SUM(a.honorario)) AS monto_total_retail
        FROM asesoria a
        JOIN empresa e ON a.cod_empresa = e.cod_empresa
        WHERE e.cod_sector = 4
        GROUP BY a.id_profesional
     ) r ON p.id_profesional = r.id_profesional
WHERE p.id_profesional IN (
        SELECT a.id_profesional
        FROM asesoria a
        JOIN empresa e ON a.cod_empresa = e.cod_empresa
        WHERE e.cod_sector = 3
        INTERSECT
        SELECT a.id_profesional
        FROM asesoria a
        JOIN empresa e ON a.cod_empresa = e.cod_empresa
        WHERE e.cod_sector = 4
     )
ORDER BY p.id_profesional;

/* CASO 2: RESUMEN DE HONORARIOS */

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE REPORTE_MES PURGE';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -942 THEN RAISE; END IF;
END;
/

/* 2. Crear tabla */
CREATE TABLE REPORTE_MES (
    id_profesional          NUMBER(10),
    nombre_completo         VARCHAR2(60),
    nombre_profesion        VARCHAR2(25),
    nom_comuna              VARCHAR2(20),
    nro_asesorias           NUMBER(3),
    monto_total_honorarios  NUMBER(12,0),
    promedio_honorario      NUMBER(12,0),
    honorario_minimo        NUMBER(12,0),
    honorario_maximo        NUMBER(12,0)
);

/* 3. Insertar los datos */
INSERT INTO REPORTE_MES
SELECT
    p.id_profesional,
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre AS nombre_completo,
    pr.nombre_profesion,
    c.nom_comuna,
    COUNT(*) AS nro_asesorias,
    ROUND(SUM(a.honorario)) AS monto_total_honorarios,
    ROUND(AVG(a.honorario)) AS promedio_honorario,
    ROUND(MIN(a.honorario)) AS honorario_minimo,
    ROUND(MAX(a.honorario)) AS honorario_maximo
FROM asesoria a
JOIN profesional p ON a.id_profesional = p.id_profesional
JOIN profesion pr  ON p.cod_profesion  = pr.cod_profesion
JOIN comuna    c   ON p.cod_comuna     = c.cod_comuna
WHERE TRUNC(a.fin_asesoria,'MM') =
      ADD_MONTHS(TRUNC(ADD_MONTHS(SYSDATE,-12),'YYYY'),3)
GROUP BY
    p.id_profesional,
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre,
    pr.nombre_profesion,
    c.nom_comuna;

COMMIT;

/* 4. Mostrar resultados (Figura 3) */
SELECT *
FROM REPORTE_MES
ORDER BY id_profesional;

/* CASO 3: REPORTE ANTES DE ACTUALIZAR SUELDOS */

SELECT
    h.total_honorarios AS HONORARIO,
    p.id_profesional   AS ID_PROFESIONAL,
    p.numrun_prof      AS NUMRUM_PROF,
    p.sueldo           AS SUELDO
FROM profesional p
JOIN (
        SELECT
            a.id_profesional,
            ROUND(SUM(a.honorario)) AS total_honorarios
        FROM asesoria a
        WHERE TRUNC(a.fin_asesoria,'MM') =
              ADD_MONTHS(TRUNC(ADD_MONTHS(SYSDATE,-12),'YYYY'),2)
        GROUP BY a.id_profesional
     ) h ON p.id_profesional = h.id_profesional
ORDER BY p.id_profesional;

/* CASO 3: ACTUALIZACIÓN DE SUELDOS */

BEGIN
  MERGE INTO profesional p
  USING (
          SELECT
              a.id_profesional,
              SUM(a.honorario) AS total_honorarios
          FROM asesoria a
          WHERE TRUNC(a.fin_asesoria,'MM') =
                ADD_MONTHS(TRUNC(ADD_MONTHS(SYSDATE,-12),'YYYY'),2)
          GROUP BY a.id_profesional
       ) h
  ON (p.id_profesional = h.id_profesional)
  WHEN MATCHED THEN
    UPDATE SET p.sueldo =
        ROUND(
          CASE
            WHEN h.total_honorarios < 1000000 THEN p.sueldo * 1.10
            ELSE p.sueldo * 1.15
          END
        );
END;
/
COMMIT;


/* CASO 3: REPORTE DESPUÉS DE ACTUALIZAR SUELDOS */

SELECT
    h.total_honorarios AS HONORARIO,
    p.id_profesional   AS ID_PROFESIONAL,
    p.numrun_prof      AS NUMRUM_PROF,
    p.sueldo           AS SUELDO
FROM profesional p
JOIN (
        SELECT
            a.id_profesional,
            ROUND(SUM(a.honorario)) AS total_honorarios
        FROM asesoria a
        WHERE TRUNC(a.fin_asesoria,'MM') =
              ADD_MONTHS(TRUNC(ADD_MONTHS(SYSDATE,-12),'YYYY'),2)
        GROUP BY a.id_profesional
     ) h ON p.id_profesional = h.id_profesional
ORDER BY p.id_profesional;

SELECT p.id_profesional, p.sueldo
FROM profesional p
WHERE p.id_profesional = 50;


