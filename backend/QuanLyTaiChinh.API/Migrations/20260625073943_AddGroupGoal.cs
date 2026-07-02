using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace QuanLyTaiChinh.API.Migrations
{
    /// <inheritdoc />
    public partial class AddGroupGoal : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "GoalAmount",
                table: "Groups",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<string>(
                name: "GoalName",
                table: "Groups",
                type: "nvarchar(max)",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "GoalAmount",
                table: "Groups");

            migrationBuilder.DropColumn(
                name: "GoalName",
                table: "Groups");
        }
    }
}
