using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using RobloxServer.Data;

namespace RobloxServer.Controllers;

[ApiController]
public class GameController : ControllerBase
{
    private readonly AppDbContext _db;
    private readonly IConfiguration _config;

    public GameController(AppDbContext db, IConfiguration config)
    {
        _db = db;
        _config = config;
    }

    // Novetus endpoint: inicia o cliente e retorna o script Lua de conexão
    [HttpGet("/Game/visit.ashx")]
    [HttpPost("/Game/visit.ashx")]
    public async Task<IActionResult> Visit(
        [FromQuery] string? ticket,
        [FromQuery] long? placeId,
        [FromQuery] string? gameId)
    {
        string username = "Guest";

        if (!string.IsNullOrEmpty(ticket))
        {
            var user = await _db.Users.FirstOrDefaultAsync(u => u.Username == ticket);
            if (user != null) username = user.Username;
        }

        var serverAddress = _config["Game:ServerAddress"] ?? "localhost";
        var serverPort = _config["Game:ServerPort"] ?? "53640";

        var script = $@"return {{
    ['JobId'] = ""{Guid.NewGuid()}"",
    ['Status'] = ""OK"",
    ['joinScriptUrl'] = ""http://{serverAddress}:{serverPort}/game/join.ashx?UserID=0&ticket={ticket}&placeId={placeId}&version=1"",
    ['authenticationUrl'] = ""http://{serverAddress}/login/negotiate.ashx"",
    ['authenticationTicket'] = ""{Guid.NewGuid()}"",
    ['clientPort'] = {serverPort},
    ['serverPort'] = {serverPort},
    ['MachineAddress'] = ""{serverAddress}"",
    ['PingUrl'] = ""http://{serverAddress}/Game/gpud/"",
    ['PingInterval'] = 0,
}}";

        return Content(script, "text/plain");
    }

    // Novetus endpoint: inicializa o mapa/lugar
    [HttpGet("/Game/PlaceLauncher.ashx")]
    [HttpPost("/Game/PlaceLauncher.ashx")]
    public IActionResult PlaceLauncher(
        [FromQuery] long? placeId,
        [FromQuery] string? ticket,
        [FromQuery] string? request)
    {
        var serverAddress = _config["Game:ServerAddress"] ?? "localhost";
        var serverPort = _config["Game:ServerPort"] ?? "53640";
        var resolvedPlaceId = placeId ?? 1818;

        var response = $@"<Settings>
  <PlaceId>{resolvedPlaceId}</PlaceId>
  <Status>200</Status>
  <JoinScriptUrl>http://{serverAddress}:{serverPort}/Game/join.ashx?placeId={resolvedPlaceId}&amp;ticket={ticket}</JoinScriptUrl>
  <AuthenticationUrl>http://{serverAddress}/login/negotiate.ashx</AuthenticationUrl>
  <AuthenticationTicket>{Guid.NewGuid()}</AuthenticationTicket>
  <MachineAddress>{serverAddress}</MachineAddress>
  <ServerPort>{serverPort}</ServerPort>
</Settings>";

        return Content(response, "text/xml");
    }

    // Endpoint de negociação de autenticação (login pelo cliente)
    [HttpGet("/login/negotiate.ashx")]
    [HttpPost("/login/negotiate.ashx")]
    public async Task<IActionResult> Negotiate(
        [FromQuery] string? username,
        [FromQuery] string? password)
    {
        if (string.IsNullOrEmpty(username))
            return Content("FAIL", "text/plain");

        var user = await _db.Users.FirstOrDefaultAsync(u => u.Username == username);

        if (user == null || string.IsNullOrEmpty(password) || !BCrypt.Net.BCrypt.Verify(password, user.PasswordHash))
            return Content("FAIL", "text/plain");

        var ticket = Convert.ToBase64String(System.Text.Encoding.UTF8.GetBytes($"{user.Id}:{user.Username}:{DateTime.UtcNow.Ticks}"));
        return Content(ticket, "text/plain");
    }
}
