namespace MetroApi.Models;

public class Trip
{
    public int Id { get; set; }
    public string StationName { get; set;} = string.Empty;
    public decimal Fare { get; set; } = 0.00m;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public int CardId { get; set; }
    public Card Card { get; set; } = null!;
}