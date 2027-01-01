#pragma once
#include <vector>
#include "LPTypes.h"

namespace lp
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
		{"FloorA", 240, 222, 190, .5f, 0, 0}, {"FloorB", 176, 204, 194, .5f, 0, 0}, {"Wall", 248, 214, 160, .85f, 0, 0},
		{"Pink", 245, 150, 165, .6f, 0, 0}, {"Leaf", 72, 158, 88, .7f, 0, 0}, {"Slime", 150, 226, 60, .15f, 0, .25f},
		{"Ice", 190, 232, 240, .1f, 0, 0}, {"Rubber", 58, 56, 72, .8f, 0, 0}, {"Orange", 246, 138, 40, .55f, 0, 0},
		{"Lamp", 255, 226, 160, .5f, 0, 6}, {"Screen", 120, 240, 190, .5f, 0, 2}, {"Alarm", 240, 60, 60, .5f, 0, 2}, {"Night", 40, 34, 56, .9f, 0, 0},
		{"Field", 62, 104, 96, .95f, 0, .12f}, {"FieldFar", 48, 82, 98, .95f, 0, .12f}, {"Star", 255, 244, 214, .9f, 0, 3}, {"StarDim", 226, 208, 176, .9f, 0, 1.5f},
		{"Dust", 176, 176, 188, .95f, 0, 0}, {"DustDark", 138, 138, 154, .95f, 0, 0}, {"Sea", 44, 118, 196, .6f, 0, .5f}, {"Land", 84, 168, 92, .8f, 0, .5f}, {"Cloud", 250, 252, 255, .9f, 0, .6f},
	};
	return List;
}
/** "Tint" slots take the object's own colour, and "TintDark" a deeper version. Order follows lp::Colour. */
inline const Paint& HuePaint(Colour C)
{
	static const Paint List[] = {
		{"Red", 222, 62, 58, .5f, 0, 0}, {"Yellow", 250, 200, 48, .5f, 0, 0}, {"Blue", 58, 124, 214, .5f, 0, 0},
		{"Green", 70, 172, 92, .5f, 0, 0}, {"Purple", 142, 86, 190, .5f, 0, 0}, {"Cream", 246, 230, 200, .5f, 0, 0}};
	return List[static_cast<size_t>(C)];
}
constexpr uint8_t SkinTones[6][3] = {{255, 214, 184}, {236, 182, 142}, {200, 140, 100}, {166, 110, 76}, {126, 82, 58}, {206, 224, 236}}; // the last is for A Gentleman
}
