# Guion del video de defensa — Evaluación Final Transversal

La defensa de la EFT es un **video individual de 5 a 10 minutos**. Vale el 80% de la EFT, y
la EFT vale el 40% del ramo: es el 32% de la nota final en un solo archivo.

Este guion está ordenado por **peso de la pauta**, no por orden cronológico del proyecto. El
API Manager, el IDaaS y el despliegue suman 61%; Kafka, que es lo último que construimos,
vale 15%. El tiempo de pantalla sigue esa proporción.

---

## Los 14 indicadores y dónde se responden

| Bloque | Peso | Minuto del video |
|---|---|---|
| **API Manager** | **35%** | 2:00 – 4:30 |
| instancia creada en la nube | 7% | 2:00 |
| rutas configuradas hacia el backend | 9% | 2:30 |
| expone los endpoints y el frontend los consume | 9% | 3:15 |
| valida el JWT: rechaza inválidos, acepta válidos | 10% | 3:45 |
| **RabbitMQ** | **24%** | 5:15 – 7:00 |
| dos nodos configurados | 2% | 5:15 |
| clúster con esos dos nodos | 5% | 5:30 |
| tres colas para funcionalidades distintas | 6% | 5:50 |
| una DLQ por cada cola | 6% | 6:15 |
| exchanges direct y topic | 5% | 6:40 |
| **IDaaS** | **17%** | 0:45 – 2:00 |
| tenant creado con usuarios almacenados | 6% | 0:45 |
| OAuth 2.0 / OpenID Connect con JWT válido | 11% | 1:15 |
| **Kafka** | **15%** | 7:00 – 8:30 |
| dos tópicos con 3 particiones y 3 réplicas | 9% | 7:00 |
| Kafka-UI con docker-compose administrando brokers y tópicos | 6% | 7:45 |
| **Despliegue cloud** | **9%** | 4:30 – 5:15 |
| backend y frontend desplegados, activos e integrados | 9% | 4:30 |

---

## Antes de grabar

Ver también `06-antes-de-presentar.md`, que tiene el runbook completo de AWS.

1. **Iniciar el lab de AWS Academy** (Start Lab en Canvas). Sin esto no hay nada que mostrar
   y es el 61% de la nota.
2. **Encender la instancia EC2** `i-0f8db5d98822339d6` si está detenida. Los microservicios
   son unidades systemd habilitadas, así que arrancan solos.
3. **Verificar que responde**: `curl https://j9w6eomnw5.execute-api.us-east-1.amazonaws.com/health`
4. **Levantar Kafka en local**:
   ```bash
   docker compose -f infra/kafka/docker-compose.yml up -d
   docker compose -f infra/kafka-ui/docker-compose.yml up -d
   ```
5. **Dejar abiertas estas pestañas, en este orden**, para no buscar nada durante la grabación:
   1. Portal de Entra External ID → Usuarios del tenant
   2. AWS → API Gateway → `pedidos360-http-api` → Rutas
   3. AWS → API Gateway → Autorizadores → `8gbv89`
   4. El frontend en Amplify: `https://main.d1pem9n2nc75cz.amplifyapp.com`
   5. RabbitMQ Management del EC2
   6. Kafka UI en `http://localhost:8088`
   7. Una terminal con el repositorio abierto
6. **Cerrar notificaciones** del sistema y de Slack o WhatsApp antes de grabar la pantalla.
7. **Probar el audio** con diez segundos de prueba antes de grabar los nueve minutos.

---

## Minuto 0:00 – 0:45 · Qué es el sistema

**En pantalla:** el diagrama de arquitectura (`arq-01-arquitectura-v2.png`) o la lámina 2 del
deck.

> "Soy Joshua Mardones. Pedidos360 es un sistema de gestión de pedidos mayoristas construido
> como seis microservicios en Spring Boot, con un frontend Angular. La identidad la resuelve
> un tenant de Microsoft Entra External ID; todo el tráfico entra por AWS API Gateway, que
> valida el token antes de dejar pasar nada al backend. Por detrás hay dos sistemas de
> mensajería que resuelven cosas distintas: un clúster RabbitMQ para el trabajo asíncrono y
> una arquitectura Kafka para el streaming y la analítica. Voy a mostrarlo funcionando en ese
> orden."

**No te extiendas.** Este minuto no tiene indicador asociado: es el hilo conductor.

---

## Minuto 0:45 – 2:00 · El IDaaS *(17%)*

### 0:45 — El tenant y sus usuarios *(6%)*

**En pantalla:** portal de Entra External ID, pestaña de usuarios.

> "Este es el tenant CIAM que creé para el proyecto. Aquí están los usuarios registrados, con
> sus roles asignados por aplicación: Pedidos.Admin, Pedidos.Vendedor y Pedidos.Cliente. El
> rol no se guarda en la base de datos del sistema, viaja dentro del token."

Muestra la lista de usuarios y abre uno para que se vea el rol asignado.

### 1:15 — Login con OAuth 2.0 y OpenID Connect *(11%)*

**En pantalla:** el frontend en Amplify, con las herramientas de desarrollador abiertas en la
pestaña Red.

> "Entro al frontend publicado. El botón de ingreso dispara el flujo de código de autorización
> con PKCE, que es el que corresponde a una aplicación de página única porque no puede guardar
> un secreto. Me autentico contra el tenant..."

Inicia sesión de verdad. Después:

> "...y el token vuelve al frontend. Aquí está el JWT decodificado: el emisor es el tenant, la
> audiencia es la API registrada, y en el claim de roles viene el rol del usuario. Este token
> es el que viaja en cada llamada."

Muestra el token decodificado en jwt.ms o en la consola. **Es el indicador individual más
pesado de este bloque: no lo apures.**

---

## Minuto 2:00 – 4:30 · El API Manager *(35%, el bloque más pesado)*

### 2:00 — La instancia en la nube *(7%)*

**En pantalla:** consola de AWS → API Gateway → listado de APIs.

> "El API Manager es AWS API Gateway. Esta es la instancia, una HTTP API desplegada en
> us-east-1. Esta es su URL de invocación, y esta es la etapa por defecto con despliegue
> automático."

Que se vea el ID de la API y la URL completa.

### 2:30 — Las rutas hacia el backend *(9%)*

**En pantalla:** la sección de Rutas.

> "Aquí están las 57 rutas publicadas hacia los seis microservicios: productos, clientes,
> pedidos, notificaciones, mensajería y analítica. Cada ruta tiene una integración HTTP que
> apunta a la IP elástica del EC2 y al puerto del microservicio que corresponde. La IP es
> elástica justamente para que la configuración del gateway no se rompa cuando la instancia se
> apaga y se enciende."

Haz scroll por la lista completa de rutas para que se vea el volumen, y abre una para mostrar
su integración.

### 3:15 — El frontend consumiendo a través del gateway *(9%)*

**En pantalla:** el frontend ya logueado, con la pestaña Red abierta.

> "Vuelvo al frontend. Al cargar el catálogo, miren el origen de las llamadas: todas van al
> dominio del API Gateway, ninguna va directo al backend. El EC2 no está expuesto al navegador."

Navega por dos o tres vistas (catálogo, pedidos, notificaciones) mostrando las peticiones en
la pestaña Red, y señala el `Authorization: Bearer` en las cabeceras.

### 3:45 — La validación del JWT *(10%)*

**En pantalla:** el autorizador en AWS, y después una terminal.

> "Esta es la integración entre el API Manager y el IDaaS: un autorizador JWT configurado con
> el emisor del tenant y las audiencias aceptadas. Está aplicado a todas las rutas."

Luego, en la terminal, los dos casos:

```bash
# Sin token: el gateway rechaza antes de tocar el backend
curl -i https://j9w6eomnw5.execute-api.us-east-1.amazonaws.com/api/v1/productos

# Con token válido: pasa
curl -i -H "Authorization: Bearer $TOKEN" \
  https://j9w6eomnw5.execute-api.us-east-1.amazonaws.com/api/v1/productos
```

> "Sin token, 401, y el backend nunca se entera. Con el token válido, 200 y la respuesta. La
> validación ocurre en el borde, no en el microservicio."

**Este es el indicador de 10%: muestra los dos casos, el que falla y el que pasa.** Es lo que
pide literalmente la pauta.

---

## Minuto 4:30 – 5:15 · Todo desplegado e integrado *(9%)*

**En pantalla:** consola de EC2, consola de Amplify, y el frontend funcionando.

Los siete artefactos corren en la instancia: el BFF y los seis microservicios, puertos 8080
a 8086.

> "El backend corre en esta instancia EC2: los microservicios son unidades systemd, así que
> levantan solas cuando la instancia enciende. El frontend está publicado en Amplify Hosting,
> con HTTPS. Y lo que acaban de ver recién es el frontend de Amplify hablando con el backend
> del EC2 a través del gateway: los tres componentes integrados."

Muestra la instancia en estado *running* y la app de Amplify con su URL.

---

## Minuto 5:15 – 7:00 · RabbitMQ *(24%)*

### 5:15 — Dos nodos *(2%)* y el clúster *(5%)*

**En pantalla:** RabbitMQ Management → Overview → Nodes.

> "El clúster de RabbitMQ corre dentro del EC2, levantado con docker-compose. Aquí están los
> dos nodos, rabbit1 y rabbit2, y aquí se ve que están unidos en un mismo clúster: no son dos
> brokers sueltos, comparten la topología."

### 5:50 — Las tres colas *(6%)*

**En pantalla:** la pestaña Queues.

> "Hay tres colas, una por funcionalidad: notificaciones, documentos y auditoría. No es una
> cola genérica repartiendo trabajo, cada una tiene un consumidor distinto y una razón de ser
> distinta."

### 6:15 — Las DLQ *(6%)*

**En pantalla:** las colas de descarte, y si alcanza, un mensaje dentro.

> "Cada cola tiene su cola de mensajes muertos. Cuando un mensaje falla tres veces, o cuando
> llega inválido y no tiene sentido reintentarlo, termina acá, y queda registrado en el log
> con el motivo. El consumidor no se cae y la cola principal no se bloquea."

Si tienes la captura `rabbit-04-dlq.png` con mensajes dentro, muéstrala.

### 6:40 — Los dos tipos de exchange *(5%)*

**En pantalla:** la pestaña Exchanges.

> "Hay dos exchanges y son de tipos distintos a propósito. El topic publica hechos que le
> pueden interesar a varios consumidores a la vez, con enrutamiento por patrón. El direct
> lleva la orden a un destinatario único. La diferencia no es técnica por capricho: responde a
> si el mensaje tiene uno o varios interesados."

---

## Minuto 7:00 – 8:30 · Kafka *(15%)*

### 7:00 — Los dos tópicos con 3 particiones y 3 réplicas *(9%)*

**En pantalla:** Kafka UI → Topics.

> "La arquitectura Kafka la levanto con docker-compose: tres nodos Zookeeper y tres brokers.
> Tres de cada uno, no dos, porque Zookeeper decide por mayoría y con dos nodos perder uno deja
> al clúster sin quorum; y porque tres brokers es el mínimo para usar factor de replicación 3
> con dos réplicas en sincronía exigidas."

Luego la lista de tópicos:

> "Estos son los dos tópicos de negocio, cada uno con tres particiones y tres réplicas. Aquí,
> cero particiones sin replicar. Entro a uno: se ve el líder y las réplicas de cada partición."

### 7:45 — Kafka-UI administrando *(6%)*

**En pantalla:** Kafka UI, recorriendo brokers, configuración y consumidores.

> "Kafka UI se levanta con su propio docker-compose, separado del clúster. Desde acá administro
> la plataforma: los tres brokers con sus 45 réplicas en sincronía; la configuración de cada
> tópico, donde se ve que uno usa política delete con siete días de retención porque guarda
> historia, y el otro compact porque guarda estado; y los grupos de consumidores, con su avance
> por partición y su lag."

Si alcanza el tiempo, cierra con la reacción en vivo:

```bash
bash infra/local/probar-streaming.sh
```

> "Publico eventos en los tópicos y el sistema reacciona solo: actualiza métricas, proyecta el
> stock y genera el aviso al cruzar el umbral, sin que nadie consulte nada."

---

## Minuto 8:30 – 9:00 · Cierre

> "En resumen: una solución distribuida de seis microservicios, con la identidad delegada en un
> IDaaS, todo el tráfico validado en el API Manager antes de entrar, desplegada en la nube, y
> dos sistemas de mensajería que conviven porque resuelven problemas distintos: RabbitMQ lleva
> tareas que hay que ejecutar y Kafka conserva hechos para quien quiera analizarlos. El código
> está en los dos repositorios de GitHub. Gracias."

---

## Errores que cuestan puntos

- **Mostrar solo el caso que funciona en la validación del JWT.** La pauta pide
  explícitamente "rechazando peticiones inválidas y aceptando las correctas". Son los dos.
- **Decir "está en la nube" sin mostrarlo.** Siete de los catorce indicadores empiezan con "el
  estudiante debe mostrar". Si no está en pantalla, no cuenta.
- **Gastar tres minutos en Kafka.** Vale 15%. El API Manager vale 35% y es menos vistoso, pero
  es donde está la nota.
- **Pasarse de diez minutos.** Es un aspecto formal de la pauta.
- **Leer el guion con voz de lectura.** Practícalo una vez y grábalo hablando.

---

## Preguntas probables

**¿Por qué PKCE y no un client secret?**
Porque el frontend es una SPA: el código se descarga al navegador y cualquiera puede leerlo.
Un secreto ahí no es secreto. PKCE reemplaza el secreto estático por uno distinto en cada
intento de login.

**¿Por qué validar el JWT en el gateway si el backend también lo valida?**
Son dos capas con propósitos distintos. El gateway rechaza en el borde lo que ni siquiera
debería llegar, y ahorra tráfico y cómputo al backend. El backend valida igual porque no
puede confiar en que el único camino hacia él sea el gateway.

**¿Por qué dos sistemas de mensajería? ¿No bastaba con uno?**
Porque transportan cosas distintas. RabbitMQ lleva una tarea que hay que ejecutar: tiene un
destinatario y, cuando se ejecuta, el mensaje desaparece. Kafka lleva un hecho que ya ocurrió:
no tiene destinatario, queda en el tópico y lo lee quien quiera, ahora o después. Con una cola
no podría sumar un consumidor nuevo sin tocar al productor.

**¿Por qué un tópico con compact y otro con delete?**
Porque uno guarda historia y el otro estado. En pedidos, que un pedido se confirme no borra
que antes se creó: los dos hechos importan y en ese orden. En stock solo interesa el último
valor de cada producto, así que Kafka conserva el último registro de cada clave y el tópico
funciona como una tabla reconstruible.

**¿Qué pasa si se cae un broker?**
Cada partición vive en tres brokers y uno es el líder. Si cae el líder, otra réplica toma el
liderazgo. Como exijo dos réplicas en sincronía y tengo tres, el sistema sigue aceptando
escrituras con un broker caído.

**¿Por qué Kafka no está en la nube?**
El EC2 es un t3.medium de 4 GB y ya corre seis microservicios más los dos nodos de RabbitMQ;
el clúster de tres Zookeeper y tres brokers no cabe. La pauta pide mostrar en la nube
docker-compose levantando servicios "de RabbitMQ **o** Kafka", y eso lo cubre el clúster de
RabbitMQ que corre dentro del EC2.

---

## Lista de verificación final

- [ ] Lab de AWS iniciado y EC2 encendido
- [ ] `curl <gateway>/health` responde
- [ ] Kafka y Kafka UI levantados en local
- [ ] Las siete pestañas abiertas en orden
- [ ] Notificaciones silenciadas
- [ ] Audio probado
- [ ] Un token válido a mano para el `curl` del minuto 3:45
- [ ] Duración entre 5 y 10 minutos
- [ ] El video es individual: tu voz, tu pantalla
