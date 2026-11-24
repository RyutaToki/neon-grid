#include "halo.h"

namespace KWin
{
KWIN_EFFECT_FACTORY_SUPPORTED(HaloEffect, "metadata.json", return HaloEffect::supported();)
}

#include "plugin.moc"
