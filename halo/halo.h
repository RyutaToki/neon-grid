#pragma once
#include <effect/offscreeneffect.h>
#include <opengl/glshader.h>
#include <opengl/gltexture.h>
#include <QTimer>
#include <memory>

namespace KWin
{

// RGB de neon-grid dentro de KWin, sin avisos globales (ninguna aplicación repinta por esto):
//  - Puntero: oculta el de KWin y lo dibuja él mismo, con las partes rojas del tema NeonGrid teñidas.
//  - Ventanas emergentes de Plasma (bandeja, calendario, notificaciones, tooltips, KRunner, OSD):
//    un shader cambia el tono de lo que sea rojo neón (bordes del tema, acento) por el del arcoíris.
class HaloEffect : public OffscreenEffect
{
    Q_OBJECT
public:
    HaloEffect();
    ~HaloEffect() override;

    static bool supported();
    bool paintScreen(const RenderTarget &renderTarget, const RenderViewport &viewport, int mask, const Region &deviceRegion, LogicalOutput *screen) override;
    bool isActive() const override;
    int requestedEffectChainPosition() const override { return 99; }

private:
    void cargarForma();
    void actualizarEstado();
    RectF zona() const;
    void repintar();
    void vigilar(EffectWindow *w);
    bool emergente(const EffectWindow *w) const;
    QStringList m_clases;                  // kwinrc [Effect-neongrid_halo] Clases: apps cuyas ventanas también se tiñen (p. ej. dolphin)
    bool m_escritorio = true;              // kwinrc Escritorio: teñir también el fondo (recuadro de selección)
    bool m_todo = false;                   // kwinrc [Effect-neongrid_halo] TenirTodo: todas las ventanas (pantalla de inicio de sesión)

    std::unique_ptr<GLShader> m_shader;
    QList<EffectWindow *> m_tenidas;

    std::unique_ptr<GLTexture> m_base;     // partes que no son rojas, tal cual
    std::unique_ptr<GLTexture> m_tinte;    // partes rojas en blanco/gris: el shader les pone el color
    QSizeF m_tam;
    QPointF m_punto;                       // punto caliente (lógico)
    QPointF m_pos;
    RectF m_pintado;
    QTimer m_latido;
    bool m_activo = false;                 // true: el puntero real está oculto y lo dibujamos nosotros
};

}
