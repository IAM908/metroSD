using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using MetroApi.Data;
using MetroApi.Models;

namespace MetroApi.Controllers
{
    [ApiController]
    [Route("[controller]")]
    public class UsersController : ControllerBase
    {
        private readonly AppDbContext _context;

        public UsersController(AppDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<ActionResult<IEnumerable<User>>> GetUsers()
        {
            return await _context.Users.ToListAsync();
        }

        [HttpGet("{id}")]
        public async Task<ActionResult<User>> GetUser(int id)
        {
            var user = await _context.Users.FindAsync(id);
            if (user == null)
            {
                return NotFound();
            }
            return user;
        }

        [HttpPost]
        public async Task<ActionResult<User>> CreateUser(User user)
        {
            _context.Users.Add(user);
            await _context.SaveChangesAsync();
            return CreatedAtAction(nameof(GetUser), new { id = user.Id }, user);
        }

        [HttpPatch("{id}/topup")]
        public async Task<ActionResult<User>> TopUpUser(int id, [FromBody] decimal amount)
        {
            if (amount <= 0)
            {
                return BadRequest("El monto debe ser mayor a cero.");
            }

            var user = await _context.Users.FindAsync(id);
            if (user == null)
            {
                return NotFound("Usuario no encontrado.");
            }

            user.Balance += amount;
            await _context.SaveChangesAsync();

            return Ok(user);
        }
    }
}