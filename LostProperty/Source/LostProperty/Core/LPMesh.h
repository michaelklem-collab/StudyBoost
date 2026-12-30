// Reads the .lpm files written by Tools/blender. Already in Unreal's units, axes and winding.
#pragma once
#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

namespace lp
{
struct MeshData
{
	struct Vertex { float Px, Py, Pz, Nx, Ny, Nz; };
	std::vector<std::string> Slots;     // material names
	std::vector<Vertex> Vertices;
	std::vector<uint32_t> Indices;      // three per triangle
	std::vector<uint16_t> TriangleSlot; // one per triangle
};
/** False, leaving Out empty, for anything damaged or truncated. */
bool ReadMesh(const uint8_t* Bytes, size_t Size, MeshData& Out);

struct Sound { int Rate = 0; int Channels = 0; std::vector<int16_t> Samples; };
/** 16-bit PCM WAV only. */
bool ReadWav(const uint8_t* Bytes, size_t Size, Sound& Out);
}
