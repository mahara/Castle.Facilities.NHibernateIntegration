#region License
// Copyright (c) 2004-2024 Castle Project - https://www.castleproject.org/
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
#endregion

#if NET7_0_OR_GREATER || NETFRAMEWORK
using System.Transactions;

using Castle.MicroKernel.Registration;
using Castle.Services.Transaction;

using NUnit.Framework;

namespace Castle.Facilities.NHibernateIntegration.Tests.Transactions
{
    //
    //  NOTE:   .NET 7.0 introduces Windows-only distributed transaction support.
    //          It still does not support cross-platform distributed transactions;
    //          otherwise, it throws System.PlatformNotSupportedException on non-Windows platforms:
    //              This platform does not support distributed transactions.
    //          -   https://github.com/dotnet/runtime/issues/715
    //              -   https://github.com/dotnet/runtime/pull/72051
    //          -   https://github.com/dotnet/runtime/issues/71769
    //          -   https://github.com/dotnet/runtime/issues/80777
    //

    [TestFixture]
    [Platform("Win")]
    [Explicit("Requires MSDTC to be running.")]
    public class DistributedTransactionsTestCase : AbstractNHibernateTestCase
    {
        protected override string ConfigurationFilePath =>
            "Transactions/TwoDatabasesConfiguration.xml";

        protected override void ConfigureContainer()
        {
            Container.Register(Component.For<RootService2>().Named("root"));
            Container.Register(Component.For<FirstDao2>().Named("myfirstdao"));
            Container.Register(Component.For<SecondDao2>().Named("myseconddao"));
            Container.Register(Component.For<OrderDao2>().Named("myorderdao"));
        }

        [Test]
        public void SuccessfulSituationWithTwoDatabases()
        {
            var service = Container.Resolve<RootService2>();
            var orderDao = Container.Resolve<OrderDao2>("myorderdao");

            try
            {
                service.TwoDbOperation_Create(false);
            }
            catch (Exception ex)
            {
                if (ex.InnerException is not null &&
                    ex.InnerException.GetType().Name == nameof(TransactionManagerCommunicationException))
                {
                    Assert.Ignore("MTS is not available.");
                }

                throw;
            }

            var blogs = service.FindAll<Blog>();
            var blogItems = service.FindAll<BlogItem>();
            var orders = orderDao.FindAll<Order>();

            Assert.That(blogs, Is.Not.Null);
            Assert.That(blogItems, Is.Not.Null);
            Assert.That(orders, Is.Not.Null);
            Assert.That(blogs, Has.Count.EqualTo(1));
            Assert.That(blogItems, Has.Count.EqualTo(1));
            Assert.That(orders, Has.Count.EqualTo(1));
        }

        [Test]
        public void ExceptionOnEndWithTwoDatabases()
        {
            var service = Container.Resolve<RootService2>();
            var orderDao = Container.Resolve<OrderDao2>("myorderdao");

            try
            {
                service.TwoDbOperation_Create(true);
            }
            catch (InvalidOperationException)
            {
                // Expected.
            }
            catch (RollbackResourceException ex)
            {
                foreach (var resource in ex.FailedResources)
                {
                    Console.WriteLine(resource.Item2);
                }

                throw;
            }

            var blogs = service.FindAll<Blog>();
            var blogItems = service.FindAll<BlogItem>();
            var orders = orderDao.FindAll<Order>();

            Assert.That(blogs, Is.Not.Null);
            Assert.That(blogItems, Is.Not.Null);
            Assert.That(orders, Is.Not.Null);
            Assert.That(blogs, Has.Count.EqualTo(0));
            Assert.That(blogItems, Has.Count.EqualTo(0));
            Assert.That(orders, Has.Count.EqualTo(0));
        }

        [Test]
        public void SuccessfulSituationWithTwoDatabasesStateless()
        {
            var service = Container.Resolve<RootService2>();
            var orderDao = Container.Resolve<OrderDao2>("myorderdao");

            try
            {
                service.TwoDbOperation_CreateStateless(false);
            }
            catch (Exception ex)
            {
                if (ex.InnerException is not null &&
                    ex.InnerException.GetType().Name == nameof(TransactionManagerCommunicationException))
                {
                    Assert.Ignore("MTS is not available.");
                }

                throw;
            }

            var blogs = service.FindAllStateless<Blog>();
            var blogItems = service.FindAllStateless<BlogItem>();
            var orders = orderDao.FindAllStateless<Order>();

            Assert.That(blogs, Is.Not.Null);
            Assert.That(blogItems, Is.Not.Null);
            Assert.That(orders, Is.Not.Null);
            Assert.That(blogs, Has.Count.EqualTo(1));
            Assert.That(blogItems, Has.Count.EqualTo(1));
            Assert.That(orders, Has.Count.EqualTo(1));
        }

        [Test]
        public void ExceptionOnEndWithTwoDatabasesStateless()
        {
            var service = Container.Resolve<RootService2>();
            var orderDao = Container.Resolve<OrderDao2>("myorderdao");

            try
            {
                service.TwoDbOperation_CreateStateless(true);
            }
            catch (InvalidOperationException)
            {
                // Expected.
            }
            catch (RollbackResourceException ex)
            {
                foreach (var resource in ex.FailedResources)
                {
                    Console.WriteLine(resource.Item2);
                }

                throw;
            }

            var blogs = service.FindAllStateless<Blog>();
            var blogItems = service.FindAllStateless<BlogItem>();
            var orders = orderDao.FindAllStateless<Order>();

            Assert.That(blogs, Is.Not.Null);
            Assert.That(blogItems, Is.Not.Null);
            Assert.That(orders, Is.Not.Null);
            Assert.That(blogs, Has.Count.EqualTo(0));
            Assert.That(blogItems, Has.Count.EqualTo(0));
            Assert.That(orders, Has.Count.EqualTo(0));
        }
    }
}
#endif
