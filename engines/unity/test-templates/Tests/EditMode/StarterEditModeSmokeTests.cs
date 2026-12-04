using NUnit.Framework;
using UnityEngine;

namespace Game.EditMode.Tests
{
    public class StarterEditModeSmokeTests
    {
        [Test]
        public void Vector3UpIsNormalized()
        {
            Assert.AreEqual(1f, Vector3.up.magnitude, 0.0001f);
        }

        [Test]
        public void StarterKitSanityAdd()
        {
            Assert.AreEqual(4, 2 + 2);
        }
    }
}
