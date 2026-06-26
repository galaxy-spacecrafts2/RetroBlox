namespace RobloxServer.Models;

public class CharacterData
{
    public int Id { get; set; }
    public int UserId { get; set; }
    public string HeadColorId { get; set; } = "Bright yellow";
    public string TorsoColorId { get; set; } = "Bright yellow";
    public string LeftArmColorId { get; set; } = "Bright yellow";
    public string RightArmColorId { get; set; } = "Bright yellow";
    public string LeftLegColorId { get; set; } = "Bright yellow";
    public string RightLegColorId { get; set; } = "Bright yellow";
    public long? ShirtAssetId { get; set; }
    public long? PantsAssetId { get; set; }
    public long? HatAssetId { get; set; }
    public long? FaceAssetId { get; set; }
    public User? User { get; set; }
}
