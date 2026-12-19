namespace MetroApi.Models;

public class User
{
    public int Id { get; set;}
    public string FullName { get; set; } = string.Empty;
    public decimal Balance { get; set; } = 0.00m;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public List<Card> Cards { get; set; } = new List<Card>();
}