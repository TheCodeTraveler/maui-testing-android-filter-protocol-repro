namespace Repro;

[TestClass]
public sealed class Test1
{
    [TestMethod]
    public void LabelText_CanBeSetAndRead()
    {
        // Arrange
        const string text = "Hello, .NET MAUI!";

        // Act
        var label = new Label { Text = text };

        // Assert
        Assert.AreEqual(text, label.Text);
    }

    [TestMethod]
    public void FailsOnPurpose()
    {
        // Arrange
        var label = new Label();

        // Act
        label.Text = "actual";

        // Assert
        Assert.AreEqual("expected", label.Text);
    }
}
