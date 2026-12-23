using Sandbox;

namespace Magnitolla;

public enum SourceType
{
	CD,
	USB,
	iPod,
	Radio
}

public class HeadUnitState
{
	public SourceType Source { get; set; } = SourceType.USB;
	public string Format { get; set; } = "AAC";
	public int Folder { get; set; } = 1;
	public int Track { get; set; } = 1;
	public string TrackTitle { get; set; } = "Beat Monster пениспенис";
	public int Bitrate { get; set; } = 128;
	public float Elapsed { get; set; }
	public bool Playing { get; set; } = true;
	public bool ShowFolderIcon { get; set; } = true;
	public bool Subwoofer { get; set; } = true;
	public bool Bass { get; set; } = true;
}
