#pragma once
#include <cstring>
#include <vector>
#include "FFTypes.h"

namespace ff
{
/** Every material in the game. Meshes name their slots after these. sRGB 0 to 255. */
struct Paint { const char* Slot; uint8_t R, G, B; float Rough, Metal, Glow; };
inline const std::vector<Paint>& Paints()
{
	static const std::vector<Paint> List = {
		{"Ink", 43, 45, 66, .6f, 0, 0}, {"Cream", 255, 240, 214, .7f, 0, 0}, {"White", 250, 250, 246, .5f, 0, 0},
		{"Brass", 232, 163, 52, .3f, .7f, 0}, {"Steel", 172, 186, 196, .35f, .6f, 0}, {"Grey", 116, 126, 140, .6f, 0, 0},
		{"Teal", 30, 136, 140, .6f, 0, 0}, {"TealDark", 20, 88, 96, .6f, 0, 0}, {"Terracotta", 214, 92, 56, .7f, 0, 0},
		{"Wood", 190, 118, 66, .65f, 0, 0}, {"WoodDark", 122, 70, 42, .65f, 0, 0}, {"Card", 214, 172, 118, .85f, 0, 0},
		{"Pink", 245, 150, 165, .6f, 0, 0}, {"Leaf", 72, 158, 88, .7f, 0, 0}, {"LeafLight", 128, 196, 84, .7f, 0, 0}, {"Slime", 150, 226, 60, .15f, 0, .25f},
		{"Ice", 190, 232, 240, .1f, 0, 0}, {"Rubber", 58, 56, 72, .8f, 0, 0}, {"Orange", 246, 138, 40, .55f, 0, 0}, {"Yellow", 250, 204, 60, .6f, 0, 0}, {"Red", 222, 62, 58, .5f, 0, 0},
		{"Lamp", 255, 226, 160, .5f, 0, 5}, {"Screen", 120, 240, 190, .5f, 0, 2}, {"Alarm", 240, 60, 60, .5f, 0, 2}, {"Night", 40, 34, 56, .9f, 0, 0},
		{"Star", 255, 244, 214, .9f, 0, 3}, {"Cloud", 250, 252, 255, .95f, 0, .25f}, {"Alien", 120, 220, 110, .4f, 0, .2f}, {"GlowPurple", 190, 100, 255, .4f, 0, 2.5f}, {"Gold", 255, 200, 60, .2f, .8f, .15f}, {"Lava", 255, 110, 30, .6f, 0, 4}, {"Fur", 70, 60, 84, .95f, 0, 0},
		// The aeroplane. A skin changes these.
		{"Body", 250, 250, 246, .35f, 0, 0}, {"Stripe", 226, 78, 66, .4f, 0, 0}, {"Trim", 250, 190, 70, .4f, .2f, 0}, {"Inner", 246, 236, 216, .7f, 0, 0}, {"Carpet", 52, 110, 140, .9f, 0, 0}, {"SeatA", 226, 92, 74, .8f, 0, 0}, {"SeatB", 246, 196, 84, .8f, 0, 0},
		// The ground. An island changes these.
		{"Sand", 250, 222, 160, .95f, 0, 0}, {"Grass", 122, 190, 84, .95f, 0, 0}, {"Rock", 150, 138, 140, .95f, 0, 0}, {"Sea", 34, 150, 190, .15f, 0, .05f}, {"Tarmac", 96, 100, 116, .95f, 0, 0},
	};
	return List;
}
inline const Paint* FindPaint(const char* Slot)
{
	for (const Paint& P : Paints()) { if (std::strcmp(P.Slot, Slot) == 0) { return &P; } }
	return nullptr;
}
/** "Tint" slots take the object's own colour, and "TintDark" a deeper version. Order follows ff::Hue. */
inline const Paint& HuePaint(Hue C)
{
	static const Paint List[] = {
		{"Red", 222, 62, 58, .5f, 0, 0}, {"Yellow", 250, 200, 48, .5f, 0, 0}, {"Blue", 58, 124, 214, .5f, 0, 0}, {"Green", 70, 172, 92, .5f, 0, 0},
		{"Purple", 142, 86, 190, .5f, 0, 0}, {"Cream", 246, 230, 200, .5f, 0, 0}, {"Orange", 246, 138, 40, .5f, 0, 0}, {"Pink", 245, 130, 170, .5f, 0, 0}};
	return List[static_cast<size_t>(C) % static_cast<size_t>(Hue::Count)];
}
constexpr uint8_t SkinTones[6][3] = {{255, 214, 184}, {236, 182, 142}, {200, 140, 100}, {166, 110, 76}, {126, 82, 58}, {206, 224, 236}};
}
