#version 440
// Lluvia de números, letras y símbolos en arcoíris (RGB) por detrás de la imagen: solo se ve donde la imagen es oscura.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float tick;
    float ancho;
    float alto;
    float celdaAncho;
    float celdaAlto;
    float intensidad;
    float caracteres;
    float tono;
};
layout(binding = 1) uniform sampler2D fondo;
layout(binding = 2) uniform sampler2D digitos;

vec3 arcoiris(float h) {
    return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void main() {
    vec2 celda = vec2(celdaAncho, celdaAlto);
    vec2 px = qt_TexCoord0 * vec2(ancho, alto);
    vec2 cel = floor(px / celda);
    vec2 uv = fract(px / celda);
    float filas = ceil(alto / celdaAlto);

    // Cada columna tiene su velocidad, su longitud de cola y su pausa entre gotas.
    float h1 = azar(vec2(cel.x, 1.0));
    float h2 = azar(vec2(cel.x, 2.0));
    float h3 = azar(vec2(cel.x, 3.0));
    float velocidad = 0.35 + 0.65 * h1;
    float cola = 10.0 + 22.0 * h2;
    float periodo = filas + cola + filas * 1.2 * h3;
    float d = floor(mod(tick * velocidad + h3 * 997.0, periodo)) - cel.y;
    if (d < 0.0) d += floor(periodo);

    vec3 base = texture(fondo, qt_TexCoord0).rgb;
    vec3 lluvia = vec3(0.0);
    if (d < cola) {
        float f = 1.0 - d / cola;
        // Algunos caracteres cambian de vez en cuando mientras caen.
        float ritmo = 0.04 + 0.12 * azar(cel + 4.0);
        float n = floor(tick * ritmo + azar(cel) * 50.0);
        float caracter = floor(azar(cel + n * vec2(3.1, 7.7)) * caracteres);
        float tinta = texture(digitos, vec2((caracter + uv.x) / caracteres, uv.y)).a;
        // mismo tono que el acento de los widgets, con una onda de color a lo ancho de la pantalla
        vec3 c = mix(vec3(1.0), arcoiris(fract(tono - qt_TexCoord0.x * 0.25)), 0.88);
        vec3 color = d < 1.0 ? mix(c, vec3(1.0), 0.45) : mix(c * 0.55, c, f);
        float brillo = dot(base, vec3(0.299, 0.587, 0.114));
        lluvia = color * tinta * pow(f, 1.5) * intensidad * (1.0 - smoothstep(0.04, 0.35, brillo));
    }
    fragColor = vec4(base + lluvia, 1.0) * qt_Opacity;
}
