namespace RobloxServer.Models;

public class ForumPost
{
    public int Id { get; set; }
    public int ThreadId { get; set; }
    public int AuthorId { get; set; }
    public string Content { get; set; } = "";
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime? EditedAt { get; set; }

    public ForumThread? Thread { get; set; }
    public User? Author { get; set; }
}
