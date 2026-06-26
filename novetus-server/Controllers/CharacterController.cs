using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;
using RobloxServer.Data;
using RobloxServer.Models;

namespace RobloxServer.Controllers;

[ApiController]
[Route("api/character")]
[Authorize]
public class CharacterController : ControllerBase
{
    private readonly AppDbContext _db;

    public CharacterController(AppDbContext db) => _db = db;

    [HttpGet]
    public async Task<IActionResult> GetCharacter()
    {
        var userId = int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)
            ?? User.FindFirstValue("sub") ?? "0");

        var character = await _db.Characters.FirstOrDefaultAsync(c => c.UserId == userId);
        if (character == null) return NotFound();

        return Ok(character);
    }

    public record UpdateCharacterRequest(
        string? HeadColorId,
        string? TorsoColorId,
        string? LeftArmColorId,
        string? RightArmColorId,
        string? LeftLegColorId,
        string? RightLegColorId,
        long? ShirtAssetId,
        long? PantsAssetId,
        long? HatAssetId,
        long? FaceAssetId
    );

    [HttpPut]
    public async Task<IActionResult> UpdateCharacter([FromBody] UpdateCharacterRequest req)
    {
        var userId = int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)
            ?? User.FindFirstValue("sub") ?? "0");

        var character = await _db.Characters.FirstOrDefaultAsync(c => c.UserId == userId);
        if (character == null) return NotFound();

        if (req.HeadColorId != null) character.HeadColorId = req.HeadColorId;
        if (req.TorsoColorId != null) character.TorsoColorId = req.TorsoColorId;
        if (req.LeftArmColorId != null) character.LeftArmColorId = req.LeftArmColorId;
        if (req.RightArmColorId != null) character.RightArmColorId = req.RightArmColorId;
        if (req.LeftLegColorId != null) character.LeftLegColorId = req.LeftLegColorId;
        if (req.RightLegColorId != null) character.RightLegColorId = req.RightLegColorId;
        if (req.ShirtAssetId.HasValue) character.ShirtAssetId = req.ShirtAssetId;
        if (req.PantsAssetId.HasValue) character.PantsAssetId = req.PantsAssetId;
        if (req.HatAssetId.HasValue) character.HatAssetId = req.HatAssetId;
        if (req.FaceAssetId.HasValue) character.FaceAssetId = req.FaceAssetId;

        await _db.SaveChangesAsync();
        return Ok(character);
    }
}
