using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace QuanLyTaiChinh.API.Migrations
{
    /// <inheritdoc />
    public partial class AddGroupAvatarUrl : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "AvatarUrl",
                table: "Groups",
                type: "nvarchar(max)",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "AvatarUrl",
                table: "Groups");
        }
    }
}
