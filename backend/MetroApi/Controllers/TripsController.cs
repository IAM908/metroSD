using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using MetroApi.Data;
using MetroApi.Models;

namespace MetroApi.Controllers
{
    [ApiController]
    [Route("[controller]")]
    public class TripsController : ControllerBase
    {
        private readonly AppDbContext _context;
        private const decimal MetroFare = 20m;

        public TripsController(AppDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<ActionResult<IEnumerable<Trip>>> GetTrips()
        {
            return await _context.Trips.ToListAsync();
        }

        [HttpGet("card/{cardId}")]
        public async Task<ActionResult<IEnumerable<Trip>>> GetTripsByCard(int cardId)
        {
            return await _context.Trips
                .Where(t => t.CardId == cardId)
                .ToListAsync();
        }

        [HttpPost("tap")]
        public async Task<IActionResult> TapCard([FromBody] TapRequest request)
        {
            var card = await _context.Cards
                .Include(c => c.User)
                .FirstOrDefaultAsync(c => c.Uid == request.CardUid);

            if (card == null)
            {
                return NotFound("Tarjeta no registrada.");
            }

            if (card.User == null)
            {
                return BadRequest("La tarjeta no tiene un usuario asociado.");
            }

            if (card.User.Balance < MetroFare)
            {
                return BadRequest("Saldo insuficiente.");
            }

            card.User.Balance -= MetroFare;

            var trip = new Trip
            {
                CardId = card.Id,
                StationName = request.Station,
                Fare = MetroFare,
                CreatedAt = DateTime.UtcNow
            };

            _context.Trips.Add(trip);
            await _context.SaveChangesAsync();

            return Ok(new
            {
                Message = "Acceso concedido",
                RemainingBalance = card.User.Balance,
                Trip = trip
            });
        }
    }

    public record TapRequest(string CardUid, string Station);
}