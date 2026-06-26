namespace RobloxServer.Models;

public class ForumThread
{
    public int Id { get; set; }
    public int CategoryId { get; set; }
    public int AuthorId { get; set; }
    public string Title { get; set; } = "";
    public bool IsPinned { get; set; }
    public bool IsLocked { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    public ForumCategory? Category { get; set; }
    public User? Author { get; set; }
    public ICollection<ForumPost> Posts { get; set; } = new List<ForumPost>();
}
