# Sabores del Noroeste: ¿dónde invertir el presupuesto de marketing?

Análisis de principio a fin con **SQL y Power BI**: auditoría de calidad de datos, KPIs por canal, dashboard y recomendaciones de inversión.

> **Datos simulados.** Sabores del Noroeste es una tienda online ficticia de productos de la Región de Murcia. Los datos (enero a noviembre de 2026) incluyen errores a propósito para practicar la limpieza.

![Dashboard de rendimiento de marketing](resumen.png)

## Resultados

- **Google Ads es el canal de pago más rentable**, con un ROAS de 6,95. El conjunto de los canales de pago está en 3,27.
- **En Influencers, cada pedido cuesta 49,98 €**, más que el ticket medio (44,82 €).
- **Los lotes regalo suponen el 60 % de las ventas de noviembre**, el mejor mes del año.
- **El 31 % de los clientes (VIP, más de 200 € de gasto) genera el 58 % de los ingresos.**

## Recomendaciones para 2027

1. **Presupuesto:** pasar la inversión de TikTok Ads (ROAS 1,10) a Google Ads de forma gradual, vigilando que no se sature.
2. **Temporada:** lanzar la campaña de lotes a mediados de octubre, antes del pico de noviembre.
3. **Clientes:** dar ventajas a los VIP para retenerlos e incentivar a los 152 clientes recurrentes que ya han gastado entre 150 y 200 €.

## Calidad de los datos

Antes de calcular ningún KPI, revisé los datos: **13 tipos de incidencia y 152 casos detectados**.

![Página de calidad de datos](calidad_datos.png)

| Decisión | Qué incluye |
|---|---|
| Corregido | Ciudades, emails, fechas, estados y costes negativos |
| Unificado | 27 clientes duplicados; sus pedidos pasan al registro original |
| Excluido | Pedidos sin cliente o sin estado, cantidades no válidas, filas repetidas y filas con más clics que impresiones |
| Marcado, sin borrar | Emails vacíos o mal escritos, ciudades vacías y una campaña con un canal inexistente |
| Pendiente de consultar | Una campaña sin presupuesto y con las fechas al revés |

La limpieza está hecha con vistas SQL, así que los datos originales no se modifican.

## ¿Y si la IA hubiera hecho más?

El proyecto lo hice con la IA como tutora: me explicaba cada paso y me ayudaba con las consultas más difíciles, y yo escribía el resto y montaba el dashboard. Al terminar me pregunté qué habría pasado si le hubiera dejado hacer más, así que le pedí su propia versión con los mismos datos limpios.

![Versión hecha con IA](version_ia.png)

[Ver el vídeo de la versión con IA](version_ia.mp4)

| | Mi versión | Versión con IA |
|---|---|---|
| Herramientas | SQL y Power BI | HTML y D3, con los datos de mis vistas SQL |
| Pregunta | ¿Qué canal rinde más? | ¿Qué campañas ganan dinero y cuáles lo pierden? |
| Conclusión | Google Ads tiene el mejor ROAS de los canales de pago | El 61 % de la inversión de pago fue a campañas que pierden dinero |
| Interacción | Filtro por canal | Margen ajustable y simulador de presupuesto |

La conclusión de la versión con IA **supone un margen del 40 %**, que no sale de los datos.

**Lo que me llevo:** la IA ejecuta mucho más rápido, pero hay que revisarla. Durante el proyecto me propuso un ROAS global de 6,42 que engañaba, porque incluía ventas sin publicidad; el de los canales de pago es 3,27. Y el simulador salió de una pregunta mía: ¿el siguiente euro rinde igual que el primero?

## Limitaciones

- Cada venta se atribuye a una sola campaña, por lo que se puede infravalorar a los canales de notoriedad, como TikTok o Influencers.
- El ROAS mide ingresos, no beneficio.
- El ROAS es medio, no marginal: antes de mover presupuesto habría que probar cómo responde cada canal al aumentar la inversión.

## Archivos

| Archivo | Contenido |
|---|---|
| `analisis_sabores_noroeste.sql` | Auditoría, vistas limpias y consultas de negocio |
| `sabores_noroeste.db` | Base de datos original, con los errores (SQLite) |
| `sabores_noroeste.pbix` | Dashboard de Power BI |
| `version_ia.png` y `version_ia.mp4` | Imagen y vídeo de la versión hecha con IA |

**Para reproducirlo:** abre `sabores_noroeste.db` con DB Browser for SQLite y ejecuta el script completo. El `.pbix` se abre con Power BI Desktop.

**Técnicas:** joins, subconsultas, CTE (`WITH`), `CASE`, vistas, modelo de datos con relaciones y medidas DAX.

## Autor

**Samuel Marín Sánchez**, graduado en Marketing y estudiante del máster en marketing analítico de la Universidad de Murcia.

Proyecto de aprendizaje, realizado con la guía de un asistente de IA (Claude).
