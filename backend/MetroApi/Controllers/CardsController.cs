using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using MetroApi.Data;
using MetroApi.Models;

namespace MetroApi.Controllers
{
    [ApiController]
    [Route("[controller]")]
    public class CardsController : ControllerBase
    {
        private readonly AppDbContext _context;

        public CardsController(AppDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<ActionResult<IEnumerable<Card>>> GetCards()
        {
            return await _context.Cards.ToListAsync();
        }

        [HttpGet("{id}")]
        public async Task<ActionResult<Card>> GetCard(int id)
        {
            var card = await _context.Cards.FindAsync(id);

            if (card == null)
            {
                return NotFound();
            }
            return card;
        }

        [HttpPost]
        public async Task<ActionResult<Card>> CreateCard(Card card)
        {
            var userExists = await _context.Users.AnyAsync(u => u.Id == card.UserId);
            if (!userExists)
            {
                return BadRequest("El usuario especificado no existe.");
            }

            _context.Cards.Add(card);
            await _context.SaveChangesAsync();

            return CreatedAtAction(nameof(GetCard), new { id = card.Id }, card);
        }
    }
}