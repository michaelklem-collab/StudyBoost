#include "FFMesh.h"
#include <cmath>
#include <cstring>

namespace ff
{
namespace
{
struct ByteReader
{
	const uint8_t* At;
	size_t Left;
	bool Take(void* To, size_t Count)
	{
		if (Count > Left) { return false; }
		if (Count) { std::memcpy(To, At, Count); }
		At += Count;
		Left -= Count;
		return true;
	}
};
}

bool ReadMesh(const uint8_t* Bytes, size_t Size, MeshData& Out)
{
	Out = {};
	ByteReader R{Bytes, Size};
	MeshData M;
	char Magic[4] = {};
	uint32_t Slots = 0, Vertices = 0, Triangles = 0;
	if (!R.Take(Magic, 4) || std::memcmp(Magic, "FFM1", 4) != 0 || !R.Take(&Slots, 4) || Slots == 0 || Slots > 64) { return false; }
	for (uint32_t I = 0; I < Slots; ++I)
	{
		uint8_t Length = 0;
		char Name[256] = {};
		if (!R.Take(&Length, 1) || !R.Take(Name, Length)) { return false; }
		M.Slots.emplace_back(Name, Length);
	}
	if (!R.Take(&Vertices, 4) || !R.Take(&Triangles, 4)) { return false; }
	// Size must match exactly, which also stops a damaged count from asking for a huge allocation.
	if (static_cast<uint64_t>(Vertices) * 24 + static_cast<uint64_t>(Triangles) * 14 != R.Left || !Vertices || !Triangles) { return false; }
	M.Vertices.resize(Vertices);
	M.Indices.resize(static_cast<size_t>(Triangles) * 3);
	M.TriangleSlot.resize(Triangles);
	R.Take(M.Vertices.data(), M.Vertices.size() * 24);
	R.Take(M.Indices.data(), M.Indices.size() * 4);
	R.Take(M.TriangleSlot.data(), M.TriangleSlot.size() * 2);
	for (const MeshData::Vertex& V : M.Vertices)
	{
		if (!std::isfinite(V.Px + V.Py + V.Pz + V.Nx + V.Ny + V.Nz)) { return false; }
	}
	for (const uint32_t I : M.Indices) { if (I >= Vertices) { return false; } }
	for (const uint16_t S : M.TriangleSlot) { if (S >= Slots) { return false; } }
	Out = std::move(M);
	return true;
}

bool ReadWav(const uint8_t* Bytes, size_t Size, Sound& Out)
{
	Out = {};
	ByteReader R{Bytes, Size};
	char Id[4] = {}, Wave[4] = {};
	uint32_t Length = 0;
	if (!R.Take(Id, 4) || std::memcmp(Id, "RIFF", 4) != 0 || !R.Take(&Length, 4) || !R.Take(Wave, 4) || std::memcmp(Wave, "WAVE", 4) != 0) { return false; }
	Sound S;
	while (R.Take(Id, 4) && R.Take(&Length, 4))
	{
		if (Length > R.Left) { return false; }
		if (std::memcmp(Id, "fmt ", 4) == 0 && Length >= 16)
		{
			uint16_t Format = 0, Channels = 0, Align = 0, Bits = 0;
			uint32_t Rate = 0, PerSecond = 0;
			R.Take(&Format, 2); R.Take(&Channels, 2); R.Take(&Rate, 4); R.Take(&PerSecond, 4); R.Take(&Align, 2); R.Take(&Bits, 2);
			if (Format != 1 || Bits != 16 || Channels < 1 || Channels > 2 || Rate < 8000 || Rate > 96000) { return false; }
			S.Channels = Channels;
			S.Rate = static_cast<int>(Rate);
			Length -= 16;
		}
		else if (std::memcmp(Id, "data", 4) == 0)
		{
			if (!S.Rate || Length < 2) { return false; }
			S.Samples.resize(Length / 2);
			R.Take(S.Samples.data(), S.Samples.size() * 2);
			Out = std::move(S);
			return true;
		}
		const size_t Skip = static_cast<size_t>(Length) + (Length & 1u);
		if (Skip > R.Left) { return false; }
		R.At += Skip;
		R.Left -= Skip;
	}
	return false;
}
}
