using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using RobloxServer.Data;

namespace RobloxServer.Controllers;

[ApiController]
public class AssetController : ControllerBase
{
    private readonly AppDbContext _db;
    private readonly IWebHostEnvironment _env;

    public AssetController(AppDbContext db, IWebHostEnvironment env)
    {
        _db = db;
        _env = env;
    }

    // Entrega assets (meshes, texturas, roupas) pelo ID
    [HttpGet("/asset/")]
    [HttpGet("/asset")]
    public async Task<IActionResult> GetAsset([FromQuery] long id)
    {
        if (id <= 0)
            return BadRequest("Invalid asset ID.");

        // Procura o arquivo localmente em wwwroot/assets/{id}
        var assetsPath = Path.Combine(_env.WebRootPath, "assets");
        var possibleExtensions = new[] { ".rbxm", ".mesh", ".png", ".jpg", ".jpeg", ".xml", ".rbxl" };

        foreach (var ext in possibleExtensions)
        {
            var filePath = Path.Combine(assetsPath, $"{id}{ext}");
            if (System.IO.File.Exists(filePath))
            {
                var contentType = ext switch
                {
                    ".png" => "image/png",
                    ".jpg" or ".jpeg" => "image/jpeg",
                    ".xml" => "text/xml",
                    _ => "application/octet-stream"
                };
                var bytes = await System.IO.File.ReadAllBytesAsync(filePath);
                return File(bytes, contentType);
            }
        }

        // Asset não encontrado localmente — retorna placeholder XML vazio
        var placeholder = $@"<roblox xmlns:xmime=""http://www.w3.org/2005/05/xmlmime"" xmlns:xsi=""http://www.w3.org/2001/XMLSchema-instance"" xsi:noNamespaceSchemaLocation=""http://www.roblox.com/roblox.xsd"" version=""4"">
  <Meta name=""ExplicitAutoJoints"">true</Meta>
</roblox>";
        return Content(placeholder, "text/xml");
    }

    // Retorna dados do personagem no formato esperado pelo Novetus
    [HttpGet("/character-fetch/avatar-fetch")]
    public async Task<IActionResult> AvatarFetch([FromQuery] int userId)
    {
        var character = await _db.Characters.FirstOrDefaultAsync(c => c.UserId == userId);
        if (character == null)
            return NotFound("User not found.");

        var response = $@"<roblox>
  <Item class=""Model"">
    <Properties>
      <string name=""Name"">Character</string>
    </Properties>
    <Item class=""BodyColors"">
      <Properties>
        <string name=""HeadColor"">{character.HeadColorId}</string>
        <string name=""TorsoColor"">{character.TorsoColorId}</string>
        <string name=""LeftArmColor"">{character.LeftArmColorId}</string>
        <string name=""RightArmColor"">{character.RightArmColorId}</string>
        <string name=""LeftLegColor"">{character.LeftLegColorId}</string>
        <string name=""RightLegColor"">{character.RightLegColorId}</string>
      </Properties>
    </Item>
    {(character.ShirtAssetId.HasValue ? $"<Item class=\"Shirt\"><Properties><Content name=\"ShirtTemplate\"><url>http://www.roblox.com/asset/?id={character.ShirtAssetId}</url></Content></Properties></Item>" : "")}
    {(character.PantsAssetId.HasValue ? $"<Item class=\"Pants\"><Properties><Content name=\"PantsTemplate\"><url>http://www.roblox.com/asset/?id={character.PantsAssetId}</url></Content></Properties></Item>" : "")}
  </Item>
</roblox>";

        return Content(response, "text/xml");
    }
}
