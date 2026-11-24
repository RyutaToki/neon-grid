#include "halo.h"

#include <effect/effecthandler.h>
#include <effect/effectwindow.h>
#include <core/rendertarget.h>
#include <core/renderviewport.h>
#include <opengl/glshader.h>
#include <opengl/glshadermanager.h>
#include <opengl/glutils.h>

#include <KConfigGroup>
#include <KSharedConfig>
#include <QDateTime>
#include <QImage>
#include <opengl/glplatform.h>
#include <cmath>

namespace KWin
{

static constexpr qint64 PERIODO = 20000;    // mismo ciclo que Rgb.qml

// cambia el tono de lo rojo neón (#FF1F26 y sus mezclas) por el del arcoíris, conservando saturación y brillo
static const char *FRAG = R"GLSL(#version 140
#include "colormanagement.glsl"
uniform sampler2D sampler;
uniform vec4 modulation;
uniform float tonoRgb;
in vec2 texcoord0;
out vec4 fragColor;

vec3 rgb2hsv(vec3 c)
{
    vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
    vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
    vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
    float d = q.x - min(q.w, q.y);
    float e = 1.0e-10;
    return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c)
{
    vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
    vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
    return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void main(void)
{
    vec4 result = texture(sampler, texcoord0);
    if (result.a > 0.002) {
        vec3 c = result.rgb / result.a;
        vec3 h = rgb2hsv(c);
        float grados = min(h.x, 1.0 - h.x) * 360.0;
        float w = clamp((28.0 - grados) / 12.0, 0.0, 1.0)
                * clamp((h.y - 0.45) / 0.2, 0.0, 1.0)
                * clamp((h.z - 0.10) / 0.15, 0.0, 1.0);
        c = mix(c, hsv2rgb(vec3(tonoRgb, h.y, h.z)), w);
        result.rgb = c * result.a;
    }
    result = encodingToNits(result, sourceNamedTransferFunction, sourceTransferFunctionParams.x, sourceTransferFunctionParams.y);
    result.rgb = (colorimetryTransform * vec4(result.rgb, 1.0)).rgb;
    result *= modulation;
    result.rgb = doTonemapping(result.rgb);
    result = nitsToDestinationEncoding(result);
    fragColor = result;
}
)GLSL";

static qreal tonoActual()
{
    return double(QDateTime::currentMSecsSinceEpoch() % PERIODO) / PERIODO;
}

static QVector4D tono()
{
    const qreal h = double(QDateTime::currentMSecsSinceEpoch() % PERIODO) / PERIODO;
    const QColor c = QColor::fromHsvF(h, 1.0, 1.0);
    return QVector4D(c.redF(), c.greenF(), c.blueF(), 1.0);
}

// cuánto de «rojo neón» tiene un color (0..1): tono cerca de 0°, saturado y no oscuro
static qreal rojez(const QColor &c)
{
    if (c.alpha() == 0)
        return 0;
    const qreal h = c.hsvHueF();
    if (h < 0)
        return 0;
    const qreal dist = std::min(h, 1.0 - h) * 360.0;   // grados hasta el rojo
    const qreal s = c.hsvSaturationF(), v = c.valueF();
    const qreal fh = std::clamp((40.0 - dist) / 15.0, 0.0, 1.0);
    const qreal fs = std::clamp((s - 0.35) / 0.25, 0.0, 1.0);
    const qreal fv = std::clamp((v - 0.15) / 0.2, 0.0, 1.0);
    return fh * fs * fv;
}

HaloEffect::HaloEffect()
{
    m_pos = effects->cursorPos();
    connect(effects, &EffectsHandler::mouseChanged, this, [this](const QPointF &p, const QPointF &, Qt::MouseButtons, Qt::MouseButtons, Qt::KeyboardModifiers, Qt::KeyboardModifiers) {
        const RectF antes = zona();
        m_pos = p;
        if (m_activo)
            effects->addRepaint(antes.united(zona()));
    });
    connect(effects, &EffectsHandler::cursorShapeChanged, this, [this]() {
        cargarForma();
        repintar();
    });
    connect(effects, &EffectsHandler::hasActiveFullScreenEffectChanged, this, &HaloEffect::actualizarEstado);
    connect(effects, &EffectsHandler::windowActivated, this, &HaloEffect::actualizarEstado);
    // el tono avanza 10 veces por segundo (como Rgb.qml); de paso se vigila la pantalla completa
    m_latido.setInterval(100);
    connect(&m_latido, &QTimer::timeout, this, [this]() {
        actualizarEstado();
        repintar();
        if (m_shader && !m_tenidas.isEmpty()) {
            effects->makeOpenGLContextCurrent();
            ShaderManager::instance()->pushShader(m_shader.get());
            m_shader->setUniform("tonoRgb", float(tonoActual()));
            ShaderManager::instance()->popShader();
            for (EffectWindow *w : std::as_const(m_tenidas))
                w->addRepaintFull();
        }
    });
    m_latido.start();
    cargarForma();
    actualizarEstado();

    m_todo = KSharedConfig::openConfig(QStringLiteral("kwinrc"))->group(QStringLiteral("Effect-neongrid_halo")).readEntry("TenirTodo", false);
    m_escritorio = KSharedConfig::openConfig(QStringLiteral("kwinrc"))->group(QStringLiteral("Effect-neongrid_halo")).readEntry("Escritorio", true);
    m_clases = KSharedConfig::openConfig(QStringLiteral("kwinrc"))->group(QStringLiteral("Effect-neongrid_halo")).readEntry("Clases", QStringList{QStringLiteral("dolphin")});
    effects->makeOpenGLContextCurrent();
    m_shader = ShaderManager::instance()->generateCustomShader(ShaderTrait::MapTexture | ShaderTrait::Modulate | ShaderTrait::TransformColorspace, QByteArray(), QByteArray(FRAG));
    if (m_shader) {
        connect(effects, &EffectsHandler::windowAdded, this, &HaloEffect::vigilar);
        connect(effects, &EffectsHandler::windowDeleted, this, [this](EffectWindow *w) {
            m_tenidas.removeAll(w);
        });
        for (EffectWindow *w : effects->stackingOrder())
            vigilar(w);
    }
}

bool HaloEffect::emergente(const EffectWindow *w) const
{
    if (m_todo)
        return !w->isDNDIcon();
    if (w->isLockScreen())
        return true;      // pantalla de bloqueo de neon-grid: borde de la contraseña y botones
    const QString clase = w->windowClass().toLower();
    for (const QString &c : m_clases)
        if (!c.isEmpty() && clase.contains(c.toLower()))
            return w->isNormalWindow() || w->isDialog();
    if (!clase.contains(QLatin1String("plasmashell")) && !clase.contains(QLatin1String("krunner")) && !clase.contains(QLatin1String("kscreenlocker")))
        return false;
    if (w->isDock())
        return false;     // el panel ya va en RGB por QML
    if (w->isDesktop())
        return m_escritorio;   // el fondo va en RGB por QML, pero el recuadro de selección usa el acento rojo
    return true;
}

void HaloEffect::vigilar(EffectWindow *w)
{
    if (!m_shader || !emergente(w) || m_tenidas.contains(w))
        return;
    m_tenidas.append(w);
    redirect(w);
    setShader(w, m_shader.get());
}

HaloEffect::~HaloEffect()
{
    for (EffectWindow *w : std::as_const(m_tenidas))
        unredirect(w);
    if (m_activo)
        effects->showCursor();
    if (m_pintado.isValid())
        effects->addRepaint(m_pintado);
}

bool HaloEffect::supported()
{
    return effects->isOpenGLCompositing() && OffscreenEffect::supported();
}

void HaloEffect::cargarForma()
{
    const PlatformCursorImage cur = effects->cursorImage();
    m_base.reset();
    m_tinte.reset();
    if (cur.isNull())
        return;
    QImage img = cur.image().convertToFormat(QImage::Format_ARGB32);   // sin premultiplicar, para leer el color
    const qreal dpr = img.devicePixelRatio() > 0 ? img.devicePixelRatio() : 1.0;
    QImage base(img.size(), QImage::Format_RGBA8888_Premultiplied);
    QImage tinte(img.size(), QImage::Format_RGBA8888_Premultiplied);
    for (int y = 0; y < img.height(); ++y) {
        for (int x = 0; x < img.width(); ++x) {
            const QColor c = img.pixelColor(x, y);
            const qreal w = rojez(c);
            const qreal a = c.alphaF();
            // base: el píxel sin su parte roja (premultiplicado)
            const qreal ab = a * (1 - w);
            base.setPixelColor(x, y, QColor::fromRgbF(c.redF() * ab, c.greenF() * ab, c.blueF() * ab, ab));
            // tinte: el brillo del rojo en gris, el shader lo multiplica por el color del arcoíris
            const qreal at = a * w, v = c.valueF();
            tinte.setPixelColor(x, y, QColor::fromRgbF(v * at, v * at, v * at, at));
        }
    }
    effects->makeOpenGLContextCurrent();
    m_base = GLTexture::upload(base);
    m_tinte = GLTexture::upload(tinte);
    for (auto *t : {m_base.get(), m_tinte.get()}) {
        if (t) {
            t->setFilter(GL_LINEAR);
            t->setWrapMode(GL_CLAMP_TO_EDGE);
        }
    }
    m_tam = QSizeF(img.width() / dpr, img.height() / dpr);
    m_punto = cur.hotSpot();
}

void HaloEffect::actualizarEstado()
{
    // pantalla completa (juegos, vídeos) o efecto a pantalla completa: puntero normal de KWin
    bool fuera = effects->hasActiveFullScreenEffect();
    if (const EffectWindow *w = effects->activeWindow(); w && w->isFullScreen())
        fuera = true;
    const bool activo = !fuera;
    if (activo == m_activo)
        return;
    m_activo = activo;
    if (activo) {
        effects->hideCursor();
    } else {
        effects->showCursor();
    }
    repintar();
}

bool HaloEffect::isActive() const
{
    return m_activo || m_pintado.isValid() || !m_tenidas.isEmpty();
}

RectF HaloEffect::zona() const
{
    return RectF(m_pos.x() - m_punto.x() - 2, m_pos.y() - m_punto.y() - 2, m_tam.width() + 4, m_tam.height() + 4);
}

void HaloEffect::repintar()
{
    const RectF z = zona();
    effects->addRepaint(m_pintado.isValid() ? m_pintado.united(z) : z);
}

bool HaloEffect::paintScreen(const RenderTarget &renderTarget, const RenderViewport &viewport, int mask, const Region &deviceRegion, LogicalOutput *screen)
{
    if (!effects->paintScreen(renderTarget, viewport, mask, deviceRegion, screen))
        return false;
    if (!m_activo || !m_base || !m_tinte) {
        m_pintado = RectF();
        return true;
    }

    ShaderBinder binder(ShaderTrait::MapTexture | ShaderTrait::Modulate | ShaderTrait::TransformColorspace);
    GLShader *s = binder.shader();
    s->setColorspaceUniforms(ColorDescription::sRGB, renderTarget.colorDescription(), RenderingIntent::Perceptual);
    QMatrix4x4 mvp = viewport.projectionMatrix();
    mvp.translate(m_pos.x() - m_punto.x(), m_pos.y() - m_punto.y());
    s->setUniform(GLShader::Mat4Uniform::ModelViewProjectionMatrix, mvp);
    glEnable(GL_BLEND);
    glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA);

    s->setUniform(GLShader::Vec4Uniform::ModulationConstant, QVector4D(1, 1, 1, 1));
    m_base->bind();
    m_base->render(m_tam);
    m_base->unbind();

    s->setUniform(GLShader::Vec4Uniform::ModulationConstant, tono());
    m_tinte->bind();
    m_tinte->render(m_tam);
    m_tinte->unbind();

    glDisable(GL_BLEND);
    m_pintado = zona();
    return true;
}

}
