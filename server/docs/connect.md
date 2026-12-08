# Preview 4 wire protocol

Android and Web use the same Dart encoder. Fetch `GET /connect`, select a screen from the JSON array and open its WebSocket path on the same host. Width and height define the client surface aspect ratio. The Linux receiver allows one active socket. A disconnect destroys the virtual device. A silent client times out after eight seconds.

Binary frames contain complete eight-byte records in network byte order. Each record contains a uint16 type, a uint16 code and an int32 value. The client sends five absolute axes (type 3) followed by one synchronization record per accepted pointer event.

| Code | Meaning | Wire range |
| --- | --- | --- |
| 0 | X | 0 to 32767 |
| 1 | Y | 0 to 32767 |
| 24 | Pressure | 0 to 8192 |
| 26 | X tilt | −32767 to 32767 represents −90 to +90 degrees |
| 27 | Y tilt | Same as X tilt |

Type 0, code 0 commits the current state. Zero pressure releases contact. Type 0, code 65535 echoes its signed value in a text frame. The app sends the negative elapsed milliseconds on a monotonic clock and computes round-trip time when the reply arrives. The report counter measures frames submitted to the WebSocket. TCP orders frames and can delay later reports behind a lost segment. The format has no age or sequence field.
