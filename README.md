<div align="center">

# MetroSD

**Tu tarjeta del Metro de Santo Domingo en el teléfono: recarga sin filas, bloquea si la pierdes y ubica tu parada en segundos.**

<br />

<img src="https://skillicons.dev/icons?i=flutter,dart,cs,dotnet,postgres,git" alt="Stack tecnológico de MetroSD" />

<br /><br />

[El problema](#el-problema) · [Casos de uso](#casos-de-uso) · [Arquitectura](#arquitectura) · [Ejecución local](#ejecucion-local) · [Roadmap](#roadmap)

</div>

---

## El problema

Quien se mueve a diario en el Metro de Santo Domingo conoce tres fricciones que siguen sin resolverse:

1. **Filas en hora pico solo para recargar:** llegar a *Juan Pablo Duarte*, *Concepción Bona* o *Mamá Tingó* a las 8:00 AM y perder dos trenes en boletería solo para cargar RD$100.
2. **Perder la tarjeta es perder el saldo:** si se te extravía una tarjeta física con viajes cargados, no existe forma de bloquearla ni de pasar ese saldo a otra.
3. **Orientarse en la ciudad a ciegas:** las estaciones llevan nombres de próceres, no de las universidades, plazas o puntos clave que quedan alrededor.

**MetroSD** es un MVP diseñado para atacar esos tres puntos con una interfaz directa y de alto contraste, pensada para usarse con una sola mano camino al torniquete.

> [!IMPORTANT]
> **Alcance del proyecto:** MetroSD es un prototipo conceptual e independiente, sin afiliación oficial con la OPRET. La lectura del UID en Android utiliza comunicación nativa real mediante `MethodChannel` con el hardware NFC del dispositivo; las recargas y los pases de torniquete operan en entorno de demostración.

---

## Casos de uso

| Escenario | Situación real | Cómo lo resuelve MetroSD |
| :--- | :--- | :--- |
| **01. Tarjeta extraviada** | Se te pierde tu tarjeta principal con RD$140 de saldo al salir del trabajo. | La bloqueas con confirmación en un toque, transfieres el saldo íntegro a tu tarjeta secundaria y eliminas la extraviada sin perder el dinero. |
| **02. Hora pico sin fila** | Llegas al andén con el tiempo justo y te queda un solo viaje. | Ves de inmediato cuántos viajes equivalentes tienes (base RD$20), recargas en dos toques con montos rápidos y abres la pantalla de **Pase NFC**. |
| **03. "¿Dónde me bajo?"** | Vas hacia UNAPEC, Ágora Mall, el Teatro Nacional o la UASD y no conoces la parada exacta. | Entras a **Mapa**, recorres la línea interactiva de L1 o L2/L2B y ves los puntos reales de referencia alrededor de cada estación y sus correspondencias (*Juan Pablo Duarte* y *Eduardo Brito / Teleférico*). |
| **04. Varias tarjetas, una app** | Manejas una tarjeta personal y otra para la universidad o un familiar. | Cambias entre tarjetas deslizando el carrusel, consultas el saldo total combinado y revisas tu gasto semanal y uso por línea en **Estadísticas**. |

---

## Qué incluye este MVP

* **Billetera multi-tarjeta:** carrusel interactivo con saldo total, saldo individual y cálculo automático de viajes disponibles (`RD$20` por pasaje).
* **Lectura NFC nativa en Android:** comunicación directa por `MethodChannel('metro_go/nfc')` para detectar tarjetas físicas por proximidad y vincularlas con un alias personalizado.
* **Seguridad y control de tarjetas:** bloqueo y reactivación con confirmación, aviso contextual si una tarjeta bloqueada conserva saldo y transferencia directa entre tarjetas activas.
* **Mapa lineal interactivo (L1 y L2/L2B):** recorrido completo de estaciones —incluyendo *Pedro Mir* y las conexiones con L1/L2 y el Teleférico— con lugares reales categorizados en un radio de hasta 5 km.
* **Estadísticas de movilidad:** gasto acumulado, total de viajes, actividad semanal por día, estación más frecuente y distribución entre L1 y L2/L2B.

<br />

<div align="center">
  <img src="https://i.imgur.com/oZmXptB.gif" width="280" alt="Demo de MetroSD" />
</div>

---

## Arquitectura

El repositorio funciona como un monorepo con la aplicación móvil en Flutter y la base del backend REST en ASP.NET Core con Entity Framework Core y PostgreSQL.

```mermaid
flowchart LR
    UI["Flutter App<br/>(metro_go)"]
    NFC["Android NFC Nativo<br/>MethodChannel: metro_go/nfc"]
    API["ASP.NET Core Web API<br/>(backend/MetroApi)"]
    DB[("PostgreSQL<br/>Entity Framework Core")]

    UI <--> NFC
    UI -. "Integración REST" .-> API
    API <--> DB
