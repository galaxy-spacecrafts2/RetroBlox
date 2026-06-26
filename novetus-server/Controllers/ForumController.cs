using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using RobloxServer.Data;
using RobloxServer.Models;

namespace RobloxServer.Controllers;

[ApiController]
[Route("api/forum")]
public class ForumController : ControllerBase
{
    private readonly AppDbContext _db;

    public ForumController(AppDbContext db)
    {
        _db = db;
    }

    [HttpGet("categories")]
    public async Task<IActionResult> GetCategories()
    {
        var categories = await _db.ForumCategories
            .OrderBy(c => c.SortOrder)
            .Select(c => new
            {
                c.Id,
                c.Name,
                c.Description,
                c.IconUrl,
                ThreadCount = c.Threads.Count(),
                PostCount = c.Threads.SelectMany(t => t.Posts).Count(),
                LastThread = c.Threads
                    .OrderByDescending(t => t.UpdatedAt)
                    .Select(t => new { t.Id, t.Title, t.UpdatedAt, AuthorName = t.Author!.Username })
                    .FirstOrDefault()
            })
            .ToListAsync();

        return Ok(categories);
    }

    [HttpGet("categories/{id}/threads")]
    public async Task<IActionResult> GetThreads(int id, [FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        var category = await _db.ForumCategories.FindAsync(id);
        if (category == null) return NotFound(new { error = "Category not found." });

        var query = _db.ForumThreads
            .Where(t => t.CategoryId == id)
            .OrderByDescending(t => t.IsPinned)
            .ThenByDescending(t => t.UpdatedAt);

        var total = await query.CountAsync();
        var threads = await query
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(t => new
            {
                t.Id,
                t.Title,
                t.IsPinned,
                t.IsLocked,
                t.CreatedAt,
                t.UpdatedAt,
                AuthorName = t.Author!.Username,
                AuthorId = t.AuthorId,
                ReplyCount = t.Posts.Count() - 1,
                LastPost = t.Posts
                    .OrderByDescending(p => p.CreatedAt)
                    .Select(p => new { p.CreatedAt, AuthorName = p.Author!.Username })
                    .FirstOrDefault()
            })
            .ToListAsync();

        return Ok(new { category = new { category.Id, category.Name, category.Description }, threads, total, page, pageSize });
    }

    [HttpGet("threads/{id}")]
    public async Task<IActionResult> GetThread(int id, [FromQuery] int page = 1, [FromQuery] int pageSize = 15)
    {
        var thread = await _db.ForumThreads
            .Include(t => t.Category)
            .Include(t => t.Author)
            .FirstOrDefaultAsync(t => t.Id == id);

        if (thread == null) return NotFound(new { error = "Thread not found." });

        var query = _db.ForumPosts
            .Where(p => p.ThreadId == id)
            .OrderBy(p => p.CreatedAt);

        var total = await query.CountAsync();
        var posts = await query
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(p => new
            {
                p.Id,
                p.Content,
                p.CreatedAt,
                p.EditedAt,
                AuthorName = p.Author!.Username,
                AuthorId = p.AuthorId
            })
            .ToListAsync();

        return Ok(new
        {
            thread = new
            {
                thread.Id,
                thread.Title,
                thread.IsPinned,
                thread.IsLocked,
                thread.CreatedAt,
                CategoryId = thread.CategoryId,
                CategoryName = thread.Category!.Name
            },
            posts,
            total,
            page,
            pageSize
        });
    }

    [HttpPost("categories/{categoryId}/threads")]
    [Authorize]
    public async Task<IActionResult> CreateThread(int categoryId, [FromBody] CreateThreadRequest req)
    {
        if (string.IsNullOrWhiteSpace(req.Title) || req.Title.Length < 3)
            return BadRequest(new { error = "Title must be at least 3 characters." });

        if (string.IsNullOrWhiteSpace(req.Content) || req.Content.Length < 5)
            return BadRequest(new { error = "Post content must be at least 5 characters." });

        var category = await _db.ForumCategories.FindAsync(categoryId);
        if (category == null) return NotFound(new { error = "Category not found." });

        var userId = int.Parse(User.FindFirstValue(JwtRegisteredClaimNames.Sub)!);

        var thread = new ForumThread
        {
            CategoryId = categoryId,
            AuthorId = userId,
            Title = req.Title,
            CreatedAt = DateTime.UtcNow,
            UpdatedAt = DateTime.UtcNow
        };
        _db.ForumThreads.Add(thread);
        await _db.SaveChangesAsync();

        var post = new ForumPost
        {
            ThreadId = thread.Id,
            AuthorId = userId,
            Content = req.Content,
            CreatedAt = DateTime.UtcNow
        };
        _db.ForumPosts.Add(post);
        await _db.SaveChangesAsync();

        return Ok(new { threadId = thread.Id, message = "Thread created." });
    }

    [HttpPost("threads/{threadId}/posts")]
    [Authorize]
    public async Task<IActionResult> CreatePost(int threadId, [FromBody] CreatePostRequest req)
    {
        if (string.IsNullOrWhiteSpace(req.Content) || req.Content.Length < 2)
            return BadRequest(new { error = "Post content must not be empty." });

        var thread = await _db.ForumThreads.FindAsync(threadId);
        if (thread == null) return NotFound(new { error = "Thread not found." });
        if (thread.IsLocked) return BadRequest(new { error = "This thread is locked." });

        var userId = int.Parse(User.FindFirstValue(JwtRegisteredClaimNames.Sub)!);

        var post = new ForumPost
        {
            ThreadId = threadId,
            AuthorId = userId,
            Content = req.Content,
            CreatedAt = DateTime.UtcNow
        };
        _db.ForumPosts.Add(post);

        thread.UpdatedAt = DateTime.UtcNow;
        await _db.SaveChangesAsync();

        return Ok(new { postId = post.Id, message = "Reply posted." });
    }

    [HttpDelete("posts/{postId}")]
    [Authorize]
    public async Task<IActionResult> DeletePost(int postId)
    {
        var userId = int.Parse(User.FindFirstValue(JwtRegisteredClaimNames.Sub)!);
        var post = await _db.ForumPosts.FindAsync(postId);
        if (post == null) return NotFound(new { error = "Post not found." });
        if (post.AuthorId != userId) return Forbid();

        _db.ForumPosts.Remove(post);
        await _db.SaveChangesAsync();

        return Ok(new { message = "Post deleted." });
    }

    public record CreateThreadRequest(string Title, string Content);
    public record CreatePostRequest(string Content);
}
